"! <p class="shorttext synchronized" lang="EN">Tests of the configuration table buffering</p>
"! The factory reads its configuration on every execution of a point and counts
"! on both tables being fully buffered. XCO reads the technical settings from
"! the ABAP Dictionary, so this class runs in ADT only.
"! @testing zcl_apg_factory
CLASS zcl_tc_apg_table_buffer DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC
  FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.
    "! Compares the technical settings of the table with full buffering.
    METHODS assert_fully_buffered
      IMPORTING table TYPE sxco_dbt_object_name.

    METHODS given_points_then_buffered FOR TESTING.
    METHODS given_gates_then_buffered  FOR TESTING.
ENDCLASS.


CLASS zcl_tc_apg_table_buffer IMPLEMENTATION.

  METHOD assert_fully_buffered.
    DATA(settings) = xco_cp_abap_dictionary=>database_table( table )->content( )->get_technical_settings( ).

    cl_abap_unit_assert=>assert_equals( act = settings-buffering->value
                                        exp = xco_cp_database_table=>buffering->switched_on->value
                                        msg = |Buffering of { table } must be switched on| ).
    cl_abap_unit_assert=>assert_equals( act = settings-buffering_type->value
                                        exp = xco_cp_database_table=>buffering_type->full_buffering->value
                                        msg = |{ table } must be fully buffered| ).
  ENDMETHOD.

  METHOD given_points_then_buffered.
    assert_fully_buffered( 'ZAPG_POINT' ).
  ENDMETHOD.

  METHOD given_gates_then_buffered.
    assert_fully_buffered( 'ZAPG_GATE_HANDLE' ).
  ENDMETHOD.

ENDCLASS.
