*"* use this source file for your ABAP unit test classes
"! The system shortly after midnight in Athens: 1 March for the user, still
"! 28 February in UTC. Both lie in the past, so neither can be the real date.
CLASS ltd_system_fields DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES if_xco_cp_std_sy PARTIALLY IMPLEMENTED.
ENDCLASS.

CLASS ltd_system_fields IMPLEMENTATION.
  METHOD if_xco_cp_std_sy~date.
    ro_date = COND #( WHEN io_time_zone = xco_cp_time=>time_zone->user
                      THEN xco_cp_time=>date( iv_year  = '2026'
                                              iv_month = '03'
                                              iv_day   = '01' )
                      ELSE xco_cp_time=>date( iv_year  = '2026'
                                              iv_month = '02'
                                              iv_day   = '28' ) ).
  ENDMETHOD.
ENDCLASS.


CLASS ltc_user_calendar DEFINITION
  FINAL FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.
    METHODS given_midnight_then_user_date FOR TESTING.
ENDCLASS.


CLASS ltc_user_calendar IMPLEMENTATION.

  METHOD given_midnight_then_user_date.
    " ARRANGE
    DATA(cut) = NEW lcl_user_calendar( NEW ltd_system_fields( ) ).

    " ACT
    DATA(today) = cut->today( ).

    " ASSERT
    cl_abap_unit_assert=>assert_equals( act = today
                                        exp = '20260301'
                                        msg = `The clock must return the date of the user, not the UTC date` ).
  ENDMETHOD.

ENDCLASS.
