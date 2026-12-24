*"* use this source file for your ABAP unit test classes
"! Shows a day far in the future, so the logs of the tests have not expired yet.
CLASS ltd_clock DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_apg_clock.
ENDCLASS.

CLASS ltd_clock IMPLEMENTATION.
  METHOD zif_apg_clock~today.
    result = '20500301'.
  ENDMETHOD.
ENDCLASS.


"! Keeps the log instead of writing it, or refuses it.
CLASS ltd_log_db DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES if_bali_log_db PARTIALLY IMPLEMENTED.

    DATA saved_log              TYPE REF TO if_bali_log READ-ONLY.
    DATA used_2nd_db_connection TYPE abap_bool READ-ONLY.

    METHODS constructor
      IMPORTING refuses TYPE abap_bool DEFAULT abap_false.

  PRIVATE SECTION.
    DATA refuses TYPE abap_bool.
ENDCLASS.

CLASS ltd_log_db IMPLEMENTATION.
  METHOD constructor.
    me->refuses = refuses.
  ENDMETHOD.

  METHOD if_bali_log_db~save_log.
    IF refuses = abap_true.
      RAISE EXCEPTION NEW cx_bali_not_possible( ).
    ENDIF.
    saved_log              = log.
    used_2nd_db_connection = use_2nd_db_connection.
  ENDMETHOD.
ENDCLASS.


CLASS ltc_application_log DEFINITION
  FINAL FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.
    "! Logs a failure with two exceptions behind it: the wrapper of the runtime
    "! and the root cause.
    METHODS log_failure
      IMPORTING log_db TYPE REF TO ltd_log_db.

    METHODS given_failure_then_log_header FOR TESTING RAISING cx_static_check.
    METHODS given_failure_then_all_causes FOR TESTING RAISING cx_static_check.
    METHODS given_failure_then_2nd_conn   FOR TESTING.
    METHODS given_db_error_then_no_raise  FOR TESTING.
ENDCLASS.


CLASS ltc_application_log IMPLEMENTATION.

  METHOD log_failure.
    DATA(cut) = CAST zif_apg_logger( NEW zcl_apg_application_log( clock  = NEW ltd_clock( )
                                                                  log_db = log_db ) ).
    DATA(root_cause) = NEW zcx_apg_error( textid     = zcx_apg_error=>class_not_found
                                          class_name = `ZCL_MISSING` ).

    cut->log_handler_failure( NEW zcx_apg_error( textid     = zcx_apg_error=>handler_failed
                                                 class_name = `ZCL_HANDLER`
                                                 point_id   = 'MY_POINT'
                                                 seqno      = '007'
                                                 previous   = NEW cx_sy_no_handler( previous = root_cause ) ) ).
  ENDMETHOD.

  METHOD given_failure_then_log_header.
    " ARRANGE
    DATA(log_db) = NEW ltd_log_db( ).

    " ACT
    log_failure( log_db ).

    " ASSERT
    DATA(header) = log_db->saved_log->get_header( ).
    cl_abap_unit_assert=>assert_equals( act = |{ header->object } { header->subobject }|
                                        exp = `ZAPG HANDLER`
                                        msg = `The log must use the log object of the framework` ).
    cl_abap_unit_assert=>assert_equals( act = header->external_id
                                        exp = 'MY_POINT'
                                        msg = `The log must be searchable by point ID` ).
    cl_abap_unit_assert=>assert_equals( act = header->expiry_date
                                        exp = '20500331'
                                        msg = `The log must expire 30 days after the failure` ).
  ENDMETHOD.

  METHOD given_failure_then_all_causes.
    " ARRANGE
    DATA(log_db) = NEW ltd_log_db( ).

    " ACT
    log_failure( log_db ).

    " ASSERT
    DATA(items) = log_db->saved_log->get_all_items( ).
    cl_abap_unit_assert=>assert_equals( act = lines( items )
                                        exp = 3
                                        msg = `The failure and both exceptions behind it must be logged` ).
    cl_abap_unit_assert=>assert_equals( act = items[ 1 ]-item->get_message_text( )
                                        exp = `Handler ZCL_HANDLER failed at point MY_POINT, sequence 007`
                                        msg = `The first item must say which gate failed` ).
    cl_abap_unit_assert=>assert_equals( act = items[ 3 ]-item->get_message_text( )
                                        exp = `Class ZCL_MISSING does not exist`
                                        msg = `The last item must be the root cause` ).
  ENDMETHOD.

  METHOD given_failure_then_2nd_conn.
    " ARRANGE
    DATA(log_db) = NEW ltd_log_db( ).

    " ACT
    log_failure( log_db ).

    " ASSERT
    cl_abap_unit_assert=>assert_true( act = log_db->used_2nd_db_connection
                                      msg = `The log must survive a rollback of the host` ).
  ENDMETHOD.

  METHOD given_db_error_then_no_raise.
    " ARRANGE
    DATA(log_db) = NEW ltd_log_db( abap_true ).

    " ACT - an exception here would abort the host, and fails the test
    log_failure( log_db ).

    " ASSERT
    cl_abap_unit_assert=>assert_not_bound( act = log_db->saved_log
                                           msg = `The refused log must not count as saved` ).
  ENDMETHOD.

ENDCLASS.
