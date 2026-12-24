"! <p class="shorttext synchronized" lang="EN">ABAP Point Gate application log</p>
"! Writes suppressed handler failures to the Application Log, object ZAPG,
"! subobject HANDLER, with the point ID as external ID.
CLASS zcl_apg_application_log DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_apg_logger.

    "! Creates the logger with its collaborators.
    "! @parameter clock  | Supplies the day the retention period starts
    "! @parameter log_db | Database access of the Application Log
    METHODS constructor
      IMPORTING clock  TYPE REF TO zif_apg_clock
                log_db TYPE REF TO if_bali_log_db.

  PROTECTED SECTION.
  PRIVATE SECTION.
    CONSTANTS log_object        TYPE if_bali_header_setter=>ty_object    VALUE 'ZAPG'.
    CONSTANTS log_subobject     TYPE if_bali_header_setter=>ty_subobject VALUE 'HANDLER'.
    CONSTANTS retention_in_days TYPE i                                   VALUE 30.

    DATA clock  TYPE REF TO zif_apg_clock.
    DATA log_db TYPE REF TO if_bali_log_db.

    "! Builds the log of one failure: the failure itself first, then every
    "! exception behind it down to the root cause.
    METHODS build_log
      IMPORTING failure       TYPE REF TO zcx_apg_error
      RETURNING VALUE(result) TYPE REF TO if_bali_log
      RAISING   cx_bali_runtime.

    "! Wraps one exception as log item of severity error.
    METHODS as_error_item
      IMPORTING exception     TYPE REF TO cx_root
      RETURNING VALUE(result) TYPE REF TO if_bali_item_setter.
ENDCLASS.


CLASS zcl_apg_application_log IMPLEMENTATION.

  METHOD constructor.
    me->clock  = clock.
    me->log_db = log_db.
  ENDMETHOD.

  METHOD zif_apg_logger~log_handler_failure.
    TRY.
        " The second connection commits on its own: the entry survives a
        " rollback of the host, which is exactly when it is needed
        log_db->save_log( log                   = build_log( failure )
                          use_2nd_db_connection = abap_true ).
      " intentional: a log that cannot be written must not abort the host process
      CATCH cx_bali_runtime ##NO_HANDLER.
    ENDTRY.
  ENDMETHOD.

  METHOD build_log.
    result = cl_bali_log=>create_with_header(
        cl_bali_header_setter=>create( object      = log_object
                                       subobject   = log_subobject
                                       external_id = CONV #( failure->point_id )
          )->set_expiry( CONV #( clock->today( ) + retention_in_days ) ) ).

    result->add_item( as_error_item( failure ) ).

    DATA(cause) = failure->previous.
    WHILE cause IS BOUND.
      result->add_item( as_error_item( cause ) ).
      cause = cause->previous.
    ENDWHILE.
  ENDMETHOD.

  METHOD as_error_item.
    result = cl_bali_exception_setter=>create( severity  = if_bali_constants=>c_severity_error
                                               exception = exception ).
  ENDMETHOD.

ENDCLASS.
