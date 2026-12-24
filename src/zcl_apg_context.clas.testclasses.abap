CLASS ltc_context DEFINITION
  FINAL FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.
    CONSTANTS entry TYPE string VALUE `ENTRY`.

    DATA cut TYPE REF TO zif_apg_context.

    METHODS setup.

    "! Reads the value back as date and returns the T100 key of the error, or
    "! an initial key when it converts.
    METHODS date_error_of
      IMPORTING value         TYPE REF TO data
      RETURNING VALUE(result) LIKE if_t100_message=>t100key.

    METHODS given_string_then_returned    FOR TESTING RAISING zcx_apg_error.
    METHODS given_date_then_returned      FOR TESTING RAISING zcx_apg_error.
    METHODS given_int_then_returned       FOR TESTING RAISING zcx_apg_error.
    METHODS given_set_twice_then_latest   FOR TESTING RAISING zcx_apg_error.
    METHODS given_two_keys_then_both_kept FOR TESTING RAISING zcx_apg_error.
    METHODS given_value_then_has_data     FOR TESTING.
    METHODS given_missing_then_raises     FOR TESTING.
    METHODS given_struct_then_error        FOR TESTING.
    METHODS given_table_then_error         FOR TESTING.
    METHODS given_time_then_error          FOR TESTING.
    METHODS given_no_date_text_then_error  FOR TESTING.
    METHODS given_feb_31_then_error        FOR TESTING.
    METHODS given_date_text_then_converted FOR TESTING RAISING zcx_apg_error.
    METHODS given_no_date_then_initial     FOR TESTING RAISING zcx_apg_error.
ENDCLASS.


CLASS ltc_context IMPLEMENTATION.

  METHOD setup.
    cut = NEW zcl_apg_context( ).
  ENDMETHOD.

  METHOD given_string_then_returned.
    " ARRANGE
    cut->set_data( name  = `TEXT`
                   value = NEW string( `Hello` ) ).

    " ACT
    DATA(text) = cut->get_string( `TEXT` ).

    " ASSERT
    cl_abap_unit_assert=>assert_equals( act = text
                                        exp = `Hello`
                                        msg = 'Stored string was not returned unchanged' ).
  ENDMETHOD.

  METHOD given_date_then_returned.
    " ARRANGE
    DATA(today) = cl_abap_context_info=>get_system_date( ).
    cut->set_data( name  = `DATE`
                   value = REF #( today ) ).

    " ACT
    DATA(stored_date) = cut->get_date( `DATE` ).

    " ASSERT
    cl_abap_unit_assert=>assert_equals( act = stored_date
                                        exp = today
                                        msg = 'Stored date was not returned unchanged' ).
  ENDMETHOD.

  METHOD given_int_then_returned.
    " ARRANGE
    cut->set_data( name  = `NUMBER`
                   value = NEW i( 42 ) ).

    " ACT
    DATA(number) = cut->get_integer( `NUMBER` ).

    " ASSERT
    cl_abap_unit_assert=>assert_equals( act = number
                                        exp = 42
                                        msg = 'Stored integer was not returned unchanged' ).
  ENDMETHOD.

  METHOD given_set_twice_then_latest.
    " ARRANGE
    cut->set_data( name  = `TEXT`
                   value = NEW string( `First` ) ).
    cut->set_data( name  = `TEXT`
                   value = NEW string( `Second` ) ).

    " ACT
    DATA(text) = cut->get_string( `TEXT` ).

    " ASSERT
    cl_abap_unit_assert=>assert_equals( act = text
                                        exp = `Second`
                                        msg = 'Overwriting a name must keep the latest value' ).
  ENDMETHOD.

  METHOD given_two_keys_then_both_kept.
    " ARRANGE
    cut->set_data( name  = `FIRST`
                   value = NEW string( `1` ) ).

    " ACT - storing a second, different name must not touch the first
    cut->set_data( name  = `SECOND`
                   value = NEW string( `2` ) ).

    " ASSERT
    cl_abap_unit_assert=>assert_true( act = cut->has_data( `FIRST` )
                                      msg = `Storing a second name must not drop the first one` ).
    cl_abap_unit_assert=>assert_equals( act = cut->get_string( `FIRST` )
                                        exp = `1`
                                        msg = `The first value must survive unchanged` ).
    cl_abap_unit_assert=>assert_equals( act = cut->get_string( `SECOND` )
                                        exp = `2`
                                        msg = `The second value must be stored` ).
  ENDMETHOD.

  METHOD given_value_then_has_data.
    " ARRANGE
    cut->set_data( name  = `TEXT`
                   value = NEW string( `Hello` ) ).

    " ACT & ASSERT
    cl_abap_unit_assert=>assert_true( act = cut->has_data( `TEXT` )
                                      msg = 'has_data must be true for a stored name' ).
    cl_abap_unit_assert=>assert_false( act = cut->has_data( `MISSING` )
                                       msg = 'has_data must be false for an unknown name' ).
  ENDMETHOD.

  METHOD given_missing_then_raises.
    TRY.
        " ACT
        cut->get_string( `MISSING` ).
        cl_abap_unit_assert=>fail( 'Reading a missing name must raise zcx_apg_error' ).
      CATCH zcx_apg_error INTO DATA(error).
        " ASSERT
        cl_abap_unit_assert=>assert_equals( act = error->if_t100_message~t100key
                                            exp = zcx_apg_error=>context_value_missing
                                            msg = 'Missing value must raise textid context_value_missing' ).
    ENDTRY.
  ENDMETHOD.

  METHOD date_error_of.
    cut->set_data( name  = entry
                   value = value ).
    TRY.
        cut->get_date( entry ).
      CATCH zcx_apg_error INTO DATA(error).
        result = error->if_t100_message~t100key.
    ENDTRY.
  ENDMETHOD.

  METHOD given_struct_then_error.
    cl_abap_unit_assert=>assert_equals( act = date_error_of( NEW bapiret2( id = 'ZAPG' ) )
                                        exp = zcx_apg_error=>context_conversion_failed
                                        msg = `A structure must be refused, not dump` ).
  ENDMETHOD.

  METHOD given_table_then_error.
    cl_abap_unit_assert=>assert_equals( act = date_error_of( NEW string_table( ) )
                                        exp = zcx_apg_error=>context_conversion_failed
                                        msg = `An internal table must be refused, not dump` ).
  ENDMETHOD.

  METHOD given_time_then_error.
    cl_abap_unit_assert=>assert_equals( act = date_error_of( NEW t( '120000' ) )
                                        exp = zcx_apg_error=>context_conversion_failed
                                        msg = `A time must be refused, not dump` ).
  ENDMETHOD.

  METHOD given_no_date_text_then_error.
    cl_abap_unit_assert=>assert_equals( act = date_error_of( NEW string( `tomorrow` ) )
                                        exp = zcx_apg_error=>context_conversion_failed
                                        msg = `Text that is no date must not come back as a date` ).
  ENDMETHOD.

  METHOD given_feb_31_then_error.
    cl_abap_unit_assert=>assert_equals( act = date_error_of( NEW string( `20260231` ) )
                                        exp = zcx_apg_error=>context_conversion_failed
                                        msg = `A day the calendar does not have must be refused` ).
  ENDMETHOD.

  METHOD given_date_text_then_converted.
    " ARRANGE
    cut->set_data( name  = entry
                   value = NEW string( `20260228` ) ).

    " ACT & ASSERT
    cl_abap_unit_assert=>assert_equals( act = cut->get_date( entry )
                                        exp = '20260228'
                                        msg = `Text that is a calendar date must be converted` ).
  ENDMETHOD.

  METHOD given_no_date_then_initial.
    " ARRANGE - an empty date field means -no date-, not a broken value
    cut->set_data( name  = entry
                   value = NEW d( ) ).

    " ACT & ASSERT
    cl_abap_unit_assert=>assert_initial( act = cut->get_date( entry )
                                         msg = `An initial date must be returned as initial` ).
  ENDMETHOD.

ENDCLASS.
