"! <p class="shorttext synchronized" lang="EN">ABAP Point Gate execution</p>
"! Facade of the framework: executes all active handlers of a point.
"! A failing handler is converted into an error message and logged, so that
"! the remaining handlers and the host process are never aborted.
CLASS zcl_apg_execution DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_apg_execution.

    TYPES tt_messages TYPE zif_apg_handler=>tt_messages.

    "! Convenience entry point for consumers that never substitute the
    "! framework. Delegates to a new instance of this class; consumers that
    "! want to double the framework depend on {@link zif_apg_execution}.
    "! @parameter point_id | Point to execute
    "! @parameter context  | Shared execution context
    "! @parameter messages | Message container filled by the handlers
    "! @raising zcx_apg_error | Configuration or instantiation error
    CLASS-METHODS execute_gate
      IMPORTING point_id TYPE zapg_point_id
                context  TYPE REF TO zif_apg_context
      CHANGING  messages TYPE tt_messages
      RAISING   zcx_apg_error.

  PROTECTED SECTION.
  PRIVATE SECTION.
    CONSTANTS message_type_error      TYPE bapiret2-type VALUE 'E'.
    CONSTANTS message_variable_length TYPE i             VALUE 50.

    "! Returns the handler exception as message: with its own T100 key, or as
    "! ZAPG 013 naming handler, exception class and text when it has none.
    CLASS-METHODS as_error_message
      IMPORTING failure       TYPE REF TO zcx_apg_error
      RETURNING VALUE(result) TYPE bapiret2.

    "! Returns the exception a handler raised. One that its contract does not
    "! declare arrives wrapped, and the wrapper does not say what happened.
    CLASS-METHODS unwrap
      IMPORTING error         TYPE REF TO cx_root
      RETURNING VALUE(result) TYPE REF TO cx_root.
ENDCLASS.


CLASS zcl_apg_execution IMPLEMENTATION.

  METHOD execute_gate.
    DATA(execution) = NEW zcl_apg_execution( ).

    execution->zif_apg_execution~execute_gate( EXPORTING point_id = point_id
                                                         context  = context
                                               CHANGING  messages = messages ).
  ENDMETHOD.

  METHOD zif_apg_execution~execute_gate.
    DATA(handlers) = zcl_apg_factory=>get_active_handlers_for_gate( point_id = point_id
                                                                    context  = context ).

    LOOP AT handlers INTO DATA(active_handler).
      TRY.
          active_handler-handler->execute( EXPORTING context    = context
                                                     parameters = active_handler-parameters
                                           CHANGING  messages   = messages ).
        " intentional: a broken handler must not abort the host transaction
        CATCH cx_root INTO DATA(error).
          DATA(failure) = NEW zcx_apg_error( textid     = zcx_apg_error=>handler_failed
                                             class_name = |{ active_handler-handler_class }|
                                             point_id   = point_id
                                             seqno      = active_handler-seqno
                                             previous   = error ).
          INSERT as_error_message( failure ) INTO TABLE messages.
          zcl_apg_injector=>get_logger( )->log_handler_failure( failure ).
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.

  METHOD as_error_message.
    DATA(t100_error) = cl_message_helper=>get_latest_t100_exception( failure->previous ).

    IF t100_error IS BOUND AND t100_error->t100key <> if_t100_message=>default_textid.
      cl_message_helper=>set_msg_vars_for_if_msg( t100_error ).
      MESSAGE ID sy-msgid TYPE message_type_error NUMBER sy-msgno
        WITH sy-msgv1 sy-msgv2 sy-msgv3 sy-msgv4 INTO DATA(text).
    ELSE.
      DATA(error)       = unwrap( failure->previous ).
      DATA(error_class) = cl_abap_typedescr=>describe_by_object_ref( error )->get_relative_name( ).
      DATA(error_text)  = CONV bapiret2-message( error->get_text( ) ).
      MESSAGE e013(zapg) WITH failure->class_name
                              error_class
                              error_text(message_variable_length)
                              error_text+message_variable_length(message_variable_length) INTO text.
    ENDIF.

    result = VALUE #( type       = sy-msgty
                      id         = sy-msgid
                      number     = sy-msgno
                      message    = text
                      message_v1 = sy-msgv1
                      message_v2 = sy-msgv2
                      message_v3 = sy-msgv3
                      message_v4 = sy-msgv4 ).
  ENDMETHOD.

  METHOD unwrap.
    result = COND #( WHEN error IS INSTANCE OF cx_sy_no_handler AND error->previous IS BOUND
                     THEN error->previous
                     ELSE error ).
  ENDMETHOD.

ENDCLASS.
