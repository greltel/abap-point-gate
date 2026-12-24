*"* use this source file for the definition and implementation of
*"* local helper classes, interface definitions and type
*"* declarations

"! Reads the current date the way the user sees it.
CLASS lcl_user_calendar DEFINITION FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    "! Creates the calendar on top of the system fields.
    "! @parameter system_fields | Supplies the current moment
    METHODS constructor
      IMPORTING system_fields TYPE REF TO if_xco_cp_std_sy.

    "! Returns the current date in the time zone of the user.
    "! @parameter result | Date of the user in ABAP date format
    METHODS today
      RETURNING VALUE(result) TYPE d.

  PRIVATE SECTION.
    DATA system_fields TYPE REF TO if_xco_cp_std_sy.
ENDCLASS.


CLASS lcl_user_calendar IMPLEMENTATION.

  METHOD constructor.
    me->system_fields = system_fields.
  ENDMETHOD.

  METHOD today.
    " Not CL_ABAP_CONTEXT_INFO, it answers in UTC: shortly after midnight in
    " Athens that is still the day before
    result = system_fields->date( xco_cp_time=>time_zone->user )->as( xco_cp_time=>format->abap )->value.
  ENDMETHOD.

ENDCLASS.
