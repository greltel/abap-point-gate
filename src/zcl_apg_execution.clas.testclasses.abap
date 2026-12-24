CLASS ltd_handler DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_apg_handler.
    DATA was_called          TYPE abap_bool READ-ONLY.
    DATA received_parameters TYPE zif_apg_handler=>ty_parameters READ-ONLY.
ENDCLASS.

CLASS ltd_handler IMPLEMENTATION.
  METHOD zif_apg_handler~execute.
    was_called          = abap_true.
    received_parameters = parameters.
    INSERT VALUE #( type    = 'S'
                    message = 'Handler executed' ) INTO TABLE messages.
  ENDMETHOD.
ENDCLASS.


CLASS ltd_failing_handler DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_apg_handler.
ENDCLASS.

CLASS ltd_failing_handler IMPLEMENTATION.
  METHOD zif_apg_handler~execute.
    RAISE EXCEPTION NEW zcx_apg_error( textid     = zcx_apg_error=>instantiation_failed
                                       class_name = `LTD_FAILING_HANDLER` ).
  ENDMETHOD.
ENDCLASS.


"! Fails with an exception that has no T100 key, but a previous of its own.
CLASS ltd_dividing_handler DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_apg_handler.
ENDCLASS.

CLASS ltd_dividing_handler IMPLEMENTATION.
  METHOD zif_apg_handler~execute.
    RAISE EXCEPTION NEW cx_sy_zerodivide( previous = NEW cx_sy_conversion_no_number( ) ).
  ENDMETHOD.
ENDCLASS.


"! Fails the way a system reports an exception the handler contract does not
"! declare: wrapped in CX_SY_NO_HANDLER.
CLASS ltd_crashing_handler DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_apg_handler.

    METHODS constructor
      IMPORTING error TYPE REF TO cx_sy_no_handler.

  PRIVATE SECTION.
    DATA error TYPE REF TO cx_sy_no_handler.
ENDCLASS.

CLASS ltd_crashing_handler IMPLEMENTATION.
  METHOD constructor.
    me->error = error.
  ENDMETHOD.

  METHOD zif_apg_handler~execute.
    RAISE EXCEPTION error.
  ENDMETHOD.
ENDCLASS.


"! Remembers the last failure instead of writing a log.
CLASS ltd_logger DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_apg_logger.
    DATA logged_failure TYPE REF TO zcx_apg_error READ-ONLY.
ENDCLASS.

CLASS ltd_logger IMPLEMENTATION.
  METHOD zif_apg_logger~log_handler_failure.
    logged_failure = failure.
  ENDMETHOD.
ENDCLASS.


CLASS ltd_toggle DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_apg_activation_toggle.

    METHODS constructor
      IMPORTING active TYPE abap_bool.

  PRIVATE SECTION.
    DATA active TYPE abap_bool.
ENDCLASS.

CLASS ltd_toggle IMPLEMENTATION.
  METHOD constructor.
    me->active = active.
  ENDMETHOD.

  METHOD zif_apg_activation_toggle~is_active.
    result = active.
  ENDMETHOD.
ENDCLASS.

CLASS ltc_execution DEFINITION
  FINAL FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.
    CONSTANTS point_id      TYPE zapg_point_id VALUE 'TEST'.
    CONSTANTS handler_class TYPE zapg_handler_class VALUE 'LTD_HANDLER'.
    CONSTANTS toggle_class  TYPE zapg_activation_class VALUE 'LTD_TOGGLE'.

    DATA context TYPE REF TO zif_apg_context.
    DATA handler TYPE REF TO ltd_handler.
    DATA logger  TYPE REF TO ltd_logger.

    METHODS setup.
    METHODS teardown.
    METHODS inject_gate
      IMPORTING point_active TYPE zapg_active
                gate_active  TYPE zapg_active.

    "! Executes one active gate with the given handler and returns its message.
    METHODS message_of
      IMPORTING failing_handler TYPE REF TO zif_apg_handler
      RETURNING VALUE(result)   TYPE bapiret2
      RAISING   zcx_apg_error.

    METHODS given_active_gate_then_runs FOR TESTING RAISING zcx_apg_error.
    METHODS given_toggle_on_then_runs   FOR TESTING RAISING zcx_apg_error.
    METHODS given_toggle_off_then_skips FOR TESTING RAISING zcx_apg_error.
    METHODS given_point_off_then_skips  FOR TESTING RAISING zcx_apg_error.
    METHODS given_error_then_continues  FOR TESTING RAISING zcx_apg_error.
    METHODS given_params_then_passed  FOR TESTING RAISING zcx_apg_error.
    METHODS given_t100_error_then_key_kept FOR TESTING RAISING zcx_apg_error.
    METHODS given_undeclared_then_original FOR TESTING RAISING zcx_apg_error.
    METHODS given_no_t100_key_then_named   FOR TESTING RAISING zcx_apg_error.
    METHODS given_own_previous_then_outer  FOR TESTING RAISING zcx_apg_error.
    METHODS given_no_textid_then_named     FOR TESTING RAISING zcx_apg_error.
    METHODS given_error_then_logged        FOR TESTING RAISING zcx_apg_error.
ENDCLASS.


CLASS ltc_execution IMPLEMENTATION.

  METHOD setup.
    zcl_apg_injector=>clear( ).
    context = NEW zcl_apg_context( ).
    handler = NEW ltd_handler( ).
    logger  = NEW ltd_logger( ).
    zcl_apg_injector=>inject_instance( classname = handler_class
                                       instance  = handler ).
    zcl_apg_injector=>inject_logger( logger ).
  ENDMETHOD.

  METHOD teardown.
    zcl_apg_injector=>clear( ).
  ENDMETHOD.

  METHOD inject_gate.
    DATA(point_toggle) = COND zapg_activation_class(
      WHEN point_active = zcl_apg_factory=>activation_status-custom_toggle THEN toggle_class ).
    DATA(gate_toggle) = COND zapg_activation_class(
      WHEN gate_active = zcl_apg_factory=>activation_status-custom_toggle THEN toggle_class ).

    zcl_apg_injector=>inject_configurations(
        point_id       = point_id
        configurations = VALUE #( ( point_id               = point_id
                                    point_active           = point_active
                                    point_activation_class = point_toggle
                                    seqno                  = '001'
                                    handler_class          = handler_class
                                    gate_active            = gate_active
                                    gate_activation_class  = gate_toggle ) ) ).
  ENDMETHOD.

  METHOD given_active_gate_then_runs.
    " ARRANGE
    inject_gate( point_active = zcl_apg_factory=>activation_status-active
                 gate_active  = zcl_apg_factory=>activation_status-active ).
    DATA messages TYPE zif_apg_handler=>tt_messages.

    " ACT
    zcl_apg_execution=>execute_gate( EXPORTING point_id = point_id
                                               context  = context
                                     CHANGING  messages = messages ).

    " ASSERT
    cl_abap_unit_assert=>assert_true( act = handler->was_called
                                      msg = 'Handler of an active gate must be executed' ).
    cl_abap_unit_assert=>assert_not_initial( act = messages
                                             msg = 'Handler messages must reach the container' ).
  ENDMETHOD.

  METHOD given_toggle_on_then_runs.
    " ARRANGE
    inject_gate( point_active = zcl_apg_factory=>activation_status-active
                 gate_active  = zcl_apg_factory=>activation_status-custom_toggle ).
    zcl_apg_injector=>inject_instance( classname = toggle_class
                                       instance  = NEW ltd_toggle( abap_true ) ).
    DATA messages TYPE zif_apg_handler=>tt_messages.

    " ACT
    zcl_apg_execution=>execute_gate( EXPORTING point_id = point_id
                                               context  = context
                                     CHANGING  messages = messages ).

    " ASSERT
    cl_abap_unit_assert=>assert_true( act = handler->was_called
                                      msg = 'Gate with active toggle must execute its handler' ).
  ENDMETHOD.

  METHOD given_toggle_off_then_skips.
    " ARRANGE
    inject_gate( point_active = zcl_apg_factory=>activation_status-active
                 gate_active  = zcl_apg_factory=>activation_status-custom_toggle ).
    zcl_apg_injector=>inject_instance( classname = toggle_class
                                       instance  = NEW ltd_toggle( abap_false ) ).
    DATA messages TYPE zif_apg_handler=>tt_messages.

    " ACT
    zcl_apg_execution=>execute_gate( EXPORTING point_id = point_id
                                               context  = context
                                     CHANGING  messages = messages ).

    " ASSERT
    cl_abap_unit_assert=>assert_false( act = handler->was_called
                                       msg = 'Gate with inactive toggle must not execute its handler' ).
  ENDMETHOD.

  METHOD given_point_off_then_skips.
    " ARRANGE
    inject_gate( point_active = zcl_apg_factory=>activation_status-custom_toggle
                 gate_active  = zcl_apg_factory=>activation_status-active ).
    zcl_apg_injector=>inject_instance( classname = toggle_class
                                       instance  = NEW ltd_toggle( abap_false ) ).
    DATA messages TYPE zif_apg_handler=>tt_messages.

    " ACT
    zcl_apg_execution=>execute_gate( EXPORTING point_id = point_id
                                               context  = context
                                     CHANGING  messages = messages ).

    " ASSERT
    cl_abap_unit_assert=>assert_false( act = handler->was_called
                                       msg = 'Inactive point must suppress all of its gates' ).
  ENDMETHOD.

  METHOD given_error_then_continues.
    " ARRANGE - failing handler on seqno 001, normal handler on seqno 002
    zcl_apg_injector=>inject_configurations(
        point_id       = point_id
        configurations = VALUE #( ( point_id      = point_id
                                    point_active  = zcl_apg_factory=>activation_status-active
                                    seqno         = '001'
                                    handler_class = 'LTD_FAILING_HANDLER'
                                    gate_active   = zcl_apg_factory=>activation_status-active )
                                  ( point_id      = point_id
                                    point_active  = zcl_apg_factory=>activation_status-active
                                    seqno         = '002'
                                    handler_class = handler_class
                                    gate_active   = zcl_apg_factory=>activation_status-active ) ) ).
    zcl_apg_injector=>inject_instance( classname = 'LTD_FAILING_HANDLER'
                                       instance  = NEW ltd_failing_handler( ) ).
    DATA messages TYPE zif_apg_handler=>tt_messages.

    " ACT
    zcl_apg_execution=>execute_gate( EXPORTING point_id = point_id
                                               context  = context
                                     CHANGING  messages = messages ).

    " ASSERT
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( messages[ type = 'E' ] ) )
        msg = 'A failing handler must produce an error message' ).
    cl_abap_unit_assert=>assert_true(
        act = handler->was_called
        msg = 'A failing handler must not stop the following handlers' ).
  ENDMETHOD.

  METHOD given_params_then_passed.
    " ARRANGE
    zcl_apg_injector=>inject_configurations(
        point_id       = point_id
        configurations = VALUE #( ( point_id      = point_id
                                    point_active  = zcl_apg_factory=>activation_status-active
                                    seqno         = '001'
                                    handler_class = handler_class
                                    gate_active   = zcl_apg_factory=>activation_status-active
                                    param_1       = 'ALPHA'
                                    param_2       = 'BETA' ) ) ).
    DATA messages TYPE zif_apg_handler=>tt_messages.

    " ACT
    zcl_apg_execution=>execute_gate( EXPORTING point_id = point_id
                                               context  = context
                                     CHANGING  messages = messages ).

    " ASSERT
    cl_abap_unit_assert=>assert_equals( act = handler->received_parameters-param_1
                                        exp = 'ALPHA'
                                        msg = 'Gate parameters must be passed to the handler' ).
  ENDMETHOD.

  METHOD message_of.
    inject_gate( point_active = zcl_apg_factory=>activation_status-active
                 gate_active  = zcl_apg_factory=>activation_status-active ).
    zcl_apg_injector=>inject_instance( classname = handler_class
                                       instance  = failing_handler ).
    DATA messages TYPE zif_apg_handler=>tt_messages.

    zcl_apg_execution=>execute_gate( EXPORTING point_id = point_id
                                               context  = context
                                     CHANGING  messages = messages ).
    result = VALUE #( messages[ 1 ] OPTIONAL ).
  ENDMETHOD.

  METHOD given_t100_error_then_key_kept.
    " ACT
    DATA(message) = message_of( NEW ltd_failing_handler( ) ).

    " ASSERT
    cl_abap_unit_assert=>assert_equals( act = |{ message-id } { message-number }|
                                        exp = `ZAPG 003`
                                        msg = `The T100 key of the exception must reach the caller` ).
    cl_abap_unit_assert=>assert_equals( act = message-message_v1
                                        exp = 'LTD_FAILING_HANDLER'
                                        msg = `The message variables of the exception must reach the caller` ).
    cl_abap_unit_assert=>assert_equals( act = message-message
                                        exp = 'Instantiation of class LTD_FAILING_HANDLER failed'
                                        msg = `The text must still be resolved` ).
  ENDMETHOD.

  METHOD given_undeclared_then_original.
    " ARRANGE
    DATA(original) = NEW zcx_apg_error( textid     = zcx_apg_error=>class_not_found
                                        class_name = `ZCL_MISSING` ).

    " ACT
    DATA(message) = message_of( NEW ltd_crashing_handler( NEW cx_sy_no_handler( previous = original ) ) ).

    " ASSERT
    cl_abap_unit_assert=>assert_equals( act = |{ message-id } { message-number }|
                                        exp = `ZAPG 001`
                                        msg = `The original exception must be reported, not its wrapper` ).
  ENDMETHOD.

  METHOD given_no_t100_key_then_named.
    " ARRANGE
    DATA(original) = NEW cx_sy_zerodivide( ).

    " ACT
    DATA(message) = message_of( NEW ltd_crashing_handler( NEW cx_sy_no_handler( previous = original ) ) ).

    " ASSERT
    cl_abap_unit_assert=>assert_equals( act = |{ message-id } { message-number }|
                                        exp = `ZAPG 013`
                                        msg = `An exception without a T100 key needs a message of the framework` ).
    cl_abap_unit_assert=>assert_equals( act = message-message_v1
                                        exp = handler_class
                                        msg = `The message must name the handler` ).
    cl_abap_unit_assert=>assert_equals( act = message-message_v2
                                        exp = 'CX_SY_ZERODIVIDE'
                                        msg = `The message must name the original exception class` ).
  ENDMETHOD.

  METHOD given_own_previous_then_outer.
    " ACT
    DATA(message) = message_of( NEW ltd_dividing_handler( ) ).

    " ASSERT
    cl_abap_unit_assert=>assert_equals( act = message-message_v2
                                        exp = 'CX_SY_ZERODIVIDE'
                                        msg = `Only the wrapper may be skipped, not the exception of the handler` ).
  ENDMETHOD.

  METHOD given_no_textid_then_named.
    " ARRANGE - raised without a textid, so its own text only says that something was raised
    DATA(original) = NEW zcx_apg_error( ).

    " ACT
    DATA(message) = message_of( NEW ltd_crashing_handler( NEW cx_sy_no_handler( previous = original ) ) ).

    " ASSERT
    cl_abap_unit_assert=>assert_equals( act = message-message_v2
                                        exp = 'ZCX_APG_ERROR'
                                        msg = `Without a text of its own the exception class must be named` ).
  ENDMETHOD.

  METHOD given_error_then_logged.
    " ARRANGE
    DATA(error) = NEW cx_sy_no_handler( previous = NEW cx_sy_zerodivide( ) ).

    " ACT
    message_of( NEW ltd_crashing_handler( error ) ).

    " ASSERT
    cl_abap_unit_assert=>assert_bound( act = logger->logged_failure
                                       msg = `A suppressed failure must be logged` ).
    cl_abap_unit_assert=>assert_equals( act = logger->logged_failure->get_text( )
                                        exp = `Handler LTD_HANDLER failed at point TEST, sequence 001`
                                        msg = `The log must say which gate failed` ).
    cl_abap_unit_assert=>assert_equals( act = logger->logged_failure->previous
                                        exp = error
                                        msg = `The log must get the exception itself, not only its text` ).
  ENDMETHOD.

ENDCLASS.
