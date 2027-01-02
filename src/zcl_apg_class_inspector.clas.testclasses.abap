*"* use this source file for your ABAP unit test classes
"! Type information that refuses every name with the given exception.
CLASS ltd_type_information DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES lif_type_information.

    METHODS constructor
      IMPORTING error TYPE REF TO cx_sy_rtti_no_check.

  PRIVATE SECTION.
    DATA error TYPE REF TO cx_sy_rtti_no_check.
ENDCLASS.

CLASS ltd_type_information IMPLEMENTATION.
  METHOD constructor.
    me->error = error.
  ENDMETHOD.

  METHOD lif_type_information~describe.
    RAISE EXCEPTION error.
  ENDMETHOD.
ENDCLASS.


CLASS ltc_class_lookup DEFINITION
  FINAL FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.
    CONSTANTS some_class TYPE abap_classname VALUE 'ZCL_SOME_HANDLER'.

    METHODS given_unreleased_then_flagged FOR TESTING.
    METHODS given_unreleased_then_unbound FOR TESTING.
    METHODS given_syntax_err_then_no_flag FOR TESTING.
    METHODS given_syntax_err_then_unbound FOR TESTING.
ENDCLASS.


CLASS ltc_class_lookup IMPLEMENTATION.

  METHOD given_unreleased_then_flagged.
    DATA(cut) = NEW lcl_class_lookup( NEW ltd_type_information( NEW cx_sy_rtti_type_not_released( ) ) ).

    cl_abap_unit_assert=>assert_true( act = cut->is_unreleased( some_class )
                                      msg = `A class that only lacks the release must be told apart` ).
  ENDMETHOD.

  METHOD given_unreleased_then_unbound.
    DATA(cut) = NEW lcl_class_lookup( NEW ltd_type_information( NEW cx_sy_rtti_type_not_released( ) ) ).

    cl_abap_unit_assert=>assert_not_bound( act = cut->describe( some_class )
                                           msg = `A class that is not released must not count as usable` ).
  ENDMETHOD.

  METHOD given_syntax_err_then_no_flag.
    DATA(cut) = NEW lcl_class_lookup( NEW ltd_type_information( NEW cx_sy_rtti_syntax_error( ) ) ).

    cl_abap_unit_assert=>assert_false( act = cut->is_unreleased( some_class )
                                       msg = `A syntax error has nothing to do with the release` ).
  ENDMETHOD.

  METHOD given_syntax_err_then_unbound.
    DATA(cut) = NEW lcl_class_lookup( NEW ltd_type_information( NEW cx_sy_rtti_syntax_error( ) ) ).

    cl_abap_unit_assert=>assert_not_bound( act = cut->describe( some_class )
                                           msg = `A class with a syntax error must not count as usable` ).
  ENDMETHOD.

ENDCLASS.


CLASS ltc_class_inspector DEFINITION
  FINAL FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.
    DATA cut TYPE REF TO zif_apg_class_inspector.

    METHODS setup.
    METHODS given_class_then_true        FOR TESTING.
    METHODS given_interface_then_false   FOR TESTING.
    METHODS given_unknown_then_false     FOR TESTING.
    METHODS given_implementor_then_true  FOR TESTING.
    METHODS given_non_impl_then_false    FOR TESTING.
    METHODS given_unknown_impl_then_fals FOR TESTING.
    METHODS given_usable_then_released   FOR TESTING.
    METHODS given_unknown_then_no_flag   FOR TESTING.
ENDCLASS.


CLASS ltc_class_inspector IMPLEMENTATION.

  METHOD setup.
    cut = NEW zcl_apg_class_inspector( ).
  ENDMETHOD.

  METHOD given_class_then_true.
    cl_abap_unit_assert=>assert_true( act = cut->is_class( 'ZCL_APG_CONTEXT' )
                                      msg = `An existing global class must be recognized` ).
  ENDMETHOD.

  METHOD given_interface_then_false.
    cl_abap_unit_assert=>assert_false( act = cut->is_class( 'ZIF_APG_HANDLER' )
                                       msg = `An interface must not count as a class` ).
  ENDMETHOD.

  METHOD given_unknown_then_false.
    cl_abap_unit_assert=>assert_false( act = cut->is_class( 'ZCL_APG_DOES_NOT_EXIST' )
                                       msg = `An unknown name must not count as a class` ).
  ENDMETHOD.

  METHOD given_implementor_then_true.
    cl_abap_unit_assert=>assert_true(
        act = cut->implements( classname = 'ZCL_APG_ACT_TOGGLE_SAMPLE'
                               interface = zif_apg_class_inspector=>interface-toggle )
        msg = `The toggle sample must be recognized as a toggle implementor` ).
  ENDMETHOD.

  METHOD given_non_impl_then_false.
    cl_abap_unit_assert=>assert_false(
        act = cut->implements( classname = 'ZCL_APG_CONTEXT'
                               interface = zif_apg_class_inspector=>interface-toggle )
        msg = `A class that does not implement the toggle interface must be rejected` ).
  ENDMETHOD.

  METHOD given_unknown_impl_then_fals.
    cl_abap_unit_assert=>assert_false(
        act = cut->implements( classname = 'ZCL_APG_DOES_NOT_EXIST'
                               interface = zif_apg_class_inspector=>interface-handler )
        msg = `An unknown class must never be reported as an implementor` ).
  ENDMETHOD.

  METHOD given_usable_then_released.
    cl_abap_unit_assert=>assert_false( act = cut->is_unreleased( 'ZCL_APG_CONTEXT' )
                                       msg = `A usable class must not be reported as unreleased` ).
  ENDMETHOD.

  METHOD given_unknown_then_no_flag.
    cl_abap_unit_assert=>assert_false( act = cut->is_unreleased( 'ZCL_APG_DOES_NOT_EXIST' )
                                       msg = `A class that does not exist must not be reported as unreleased` ).
  ENDMETHOD.

ENDCLASS.
