*"* use this source file for your ABAP unit test classes
CLASS ltd_plain_handler DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_apg_handler.
ENDCLASS.

CLASS ltd_plain_handler IMPLEMENTATION.
  METHOD zif_apg_handler~execute.
  ENDMETHOD.
ENDCLASS.


CLASS ltd_plain_toggle DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_apg_activation_toggle.
ENDCLASS.

CLASS ltd_plain_toggle IMPLEMENTATION.
  METHOD zif_apg_activation_toggle~is_active.
    result = abap_true.
  ENDMETHOD.
ENDCLASS.


CLASS ltd_broken_handler DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_apg_handler.
    METHODS constructor.
ENDCLASS.

CLASS ltd_broken_handler IMPLEMENTATION.
  METHOD constructor.
    RAISE EXCEPTION NEW cx_sy_zerodivide( ).
  ENDMETHOD.

  METHOD zif_apg_handler~execute.
  ENDMETHOD.
ENDCLASS.


CLASS ltd_broken_toggle DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_apg_activation_toggle.
    METHODS constructor.
ENDCLASS.

CLASS ltd_broken_toggle IMPLEMENTATION.
  METHOD constructor.
    RAISE EXCEPTION NEW cx_sy_zerodivide( ).
  ENDMETHOD.

  METHOD zif_apg_activation_toggle~is_active.
  ENDMETHOD.
ENDCLASS.


"! Accepts every class name, so that the local doubles above get instantiated.
CLASS ltd_class_inspector DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_apg_class_inspector.
ENDCLASS.

CLASS ltd_class_inspector IMPLEMENTATION.
  METHOD zif_apg_class_inspector~is_class.
    result = abap_true.
  ENDMETHOD.

  METHOD zif_apg_class_inspector~implements.
    result = abap_true.
  ENDMETHOD.
ENDCLASS.


"! Knows every class name, but no class behind it is released.
CLASS ltd_unreleased DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_apg_class_inspector PARTIALLY IMPLEMENTED.
ENDCLASS.

CLASS ltd_unreleased IMPLEMENTATION.
  METHOD zif_apg_class_inspector~is_unreleased.
    result = abap_true.
  ENDMETHOD.
ENDCLASS.


CLASS ltd_logger DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_apg_logger.
ENDCLASS.

CLASS ltd_logger IMPLEMENTATION.
  METHOD zif_apg_logger~log_handler_failure.
  ENDMETHOD.
ENDCLASS.


CLASS ltc_injector DEFINITION
  FINAL FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.
    CONSTANTS mock_classname TYPE abap_classname VALUE 'LTD_PLAIN_HANDLER'.

    METHODS setup.
    METHODS teardown.

    METHODS given_mock_then_returned      FOR TESTING RAISING zcx_apg_error.
    METHODS given_wrong_type_then_raises  FOR TESTING.
    METHODS given_unknown_cls_then_raises FOR TESTING.
    METHODS given_unknown_tgl_then_raises FOR TESTING.
    METHODS given_non_impl_then_raises    FOR TESTING.
    METHODS given_cfg_twice_then_last_one FOR TESTING.
    METHODS given_clear_then_all_removed  FOR TESTING.
    METHODS given_broken_handler_then_err FOR TESTING.
    METHODS given_broken_toggle_then_err  FOR TESTING.
    METHODS given_clear_then_appl_log     FOR TESTING.
    METHODS given_unreleased_then_raises  FOR TESTING.
ENDCLASS.


CLASS ltc_injector IMPLEMENTATION.

  METHOD setup.
    zcl_apg_injector=>clear( ).
  ENDMETHOD.

  METHOD teardown.
    zcl_apg_injector=>clear( ).
  ENDMETHOD.

  METHOD given_mock_then_returned.
    " ARRANGE
    DATA(mock) = NEW ltd_plain_handler( ).
    zcl_apg_injector=>inject_instance( classname = mock_classname
                                       instance  = mock ).

    " ACT
    DATA(handler) = zcl_apg_injector=>get_handler( mock_classname ).

    " ASSERT
    cl_abap_unit_assert=>assert_equals( act = handler
                                        exp = mock
                                        msg = `Injected mock must be returned unchanged` ).
  ENDMETHOD.

  METHOD given_wrong_type_then_raises.
    " ARRANGE - a toggle registered under a name requested as handler
    zcl_apg_injector=>inject_instance( classname = mock_classname
                                       instance  = NEW ltd_plain_toggle( ) ).

    TRY.
        " ACT
        zcl_apg_injector=>get_handler( mock_classname ).
        cl_abap_unit_assert=>fail( `Wrong mock type must raise zcx_apg_error` ).
      CATCH zcx_apg_error INTO DATA(error).
        " ASSERT
        cl_abap_unit_assert=>assert_equals( act = error->if_t100_message~t100key
                                            exp = zcx_apg_error=>interface_not_implemented
                                            msg = `Wrong mock type must raise interface_not_implemented` ).
    ENDTRY.
  ENDMETHOD.

  METHOD given_unknown_cls_then_raises.
    TRY.
        " ACT
        zcl_apg_injector=>get_handler( 'ZCL_APG_DOES_NOT_EXIST' ).
        cl_abap_unit_assert=>fail( `Unknown class must raise zcx_apg_error` ).
      CATCH zcx_apg_error INTO DATA(error).
        " ASSERT
        cl_abap_unit_assert=>assert_equals( act = error->if_t100_message~t100key
                                            exp = zcx_apg_error=>class_not_found
                                            msg = `Unknown class must be reported as class_not_found` ).
    ENDTRY.
  ENDMETHOD.

  METHOD given_unknown_tgl_then_raises.
    TRY.
        " ACT
        zcl_apg_injector=>get_toggle( 'ZCL_APG_DOES_NOT_EXIST' ).
        cl_abap_unit_assert=>fail( `Unknown activation class must raise zcx_apg_error` ).
      CATCH zcx_apg_error INTO DATA(error).
        " ASSERT
        cl_abap_unit_assert=>assert_equals( act = error->if_t100_message~t100key
                                            exp = zcx_apg_error=>class_not_found
                                            msg = `Unknown activation class must be reported as class_not_found` ).
    ENDTRY.
  ENDMETHOD.

  METHOD given_non_impl_then_raises.
    TRY.
        " ACT - an existing class that is not a handler
        zcl_apg_injector=>get_handler( 'ZCL_APG_CONTEXT' ).
        cl_abap_unit_assert=>fail( `A class that is not a handler must raise zcx_apg_error` ).
      CATCH zcx_apg_error INTO DATA(error).
        " ASSERT
        cl_abap_unit_assert=>assert_equals(
            act = error->if_t100_message~t100key
            exp = zcx_apg_error=>interface_not_implemented
            msg = `A class that is not a handler must be reported as interface_not_implemented` ).
    ENDTRY.
  ENDMETHOD.

  METHOD given_cfg_twice_then_last_one.
    " ARRANGE
    zcl_apg_injector=>inject_configurations( point_id       = 'TEST'
                                             configurations = VALUE #( ( seqno = '001' ) ) ).

    " ACT
    zcl_apg_injector=>inject_configurations( point_id       = 'TEST'
                                             configurations = VALUE #( ( seqno = '002' ) ) ).

    " ASSERT
    DATA(configurations) = zcl_apg_injector=>get_configurations( 'TEST' ).
    cl_abap_unit_assert=>assert_equals( act = configurations[ 1 ]-seqno
                                        exp = '002'
                                        msg = `The last injected configuration of a point must win` ).
  ENDMETHOD.

  METHOD given_clear_then_all_removed.
    " ARRANGE
    zcl_apg_injector=>inject_instance( classname = mock_classname
                                       instance  = NEW ltd_plain_handler( ) ).
    zcl_apg_injector=>inject_configurations(
        point_id       = 'TEST'
        configurations = VALUE #( ( point_id = 'TEST' ) ) ).

    " ACT
    zcl_apg_injector=>clear( ).

    " ASSERT
    cl_abap_unit_assert=>assert_initial(
        act = zcl_apg_injector=>get_configurations( 'TEST' )
        msg = `Clear must remove injected configurations` ).

    TRY.
        " Without the mock the local class name is no longer resolvable
        zcl_apg_injector=>get_handler( mock_classname ).
        cl_abap_unit_assert=>fail( `Clear must remove injected mocks` ).
      CATCH zcx_apg_error INTO DATA(error).
        cl_abap_unit_assert=>assert_equals(
            act = error->if_t100_message~t100key
            exp = zcx_apg_error=>class_not_found
            msg = `After clear the local double name must no longer resolve` ).
    ENDTRY.
  ENDMETHOD.

  METHOD given_broken_handler_then_err.
    " ARRANGE - a handler whose constructor raises an exception of its own
    zcl_apg_injector=>inject_class_inspector( NEW ltd_class_inspector( ) ).

    TRY.
        " ACT
        zcl_apg_injector=>get_handler( 'LTD_BROKEN_HANDLER' ).
        cl_abap_unit_assert=>fail( `A failing handler constructor must raise zcx_apg_error` ).
      CATCH zcx_apg_error INTO DATA(error).
        " ASSERT
        cl_abap_unit_assert=>assert_equals( act = error->if_t100_message~t100key
                                            exp = zcx_apg_error=>instantiation_failed
                                            msg = `The host only expects zcx_apg_error from the framework` ).
    ENDTRY.
  ENDMETHOD.

  METHOD given_broken_toggle_then_err.
    " ARRANGE - a toggle whose constructor raises an exception of its own
    zcl_apg_injector=>inject_class_inspector( NEW ltd_class_inspector( ) ).

    TRY.
        " ACT
        zcl_apg_injector=>get_toggle( 'LTD_BROKEN_TOGGLE' ).
        cl_abap_unit_assert=>fail( `A failing toggle constructor must raise zcx_apg_error` ).
      CATCH zcx_apg_error INTO DATA(error).
        " ASSERT
        cl_abap_unit_assert=>assert_equals( act = error->if_t100_message~t100key
                                            exp = zcx_apg_error=>instantiation_failed
                                            msg = `The host only expects zcx_apg_error from the framework` ).
    ENDTRY.
  ENDMETHOD.

  METHOD given_clear_then_appl_log.
    " ARRANGE
    zcl_apg_injector=>inject_logger( NEW ltd_logger( ) ).

    " ACT
    zcl_apg_injector=>clear( ).

    " ASSERT
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( zcl_apg_injector=>get_logger( ) IS INSTANCE OF zcl_apg_application_log )
        msg = `Without an injected logger failures must go to the Application Log` ).
  ENDMETHOD.

  METHOD given_unreleased_then_raises.
    " ARRANGE
    zcl_apg_injector=>inject_class_inspector( NEW ltd_unreleased( ) ).

    TRY.
        " ACT
        zcl_apg_injector=>get_handler( 'ZCL_SOME_HANDLER' ).
        cl_abap_unit_assert=>fail( `A class that is not released must raise zcx_apg_error` ).
      CATCH zcx_apg_error INTO DATA(error).
        " ASSERT
        cl_abap_unit_assert=>assert_equals( act = error->if_t100_message~t100key
                                            exp = zcx_apg_error=>class_not_released
                                            msg = `The class exists, so the missing release must be named` ).
    ENDTRY.
  ENDMETHOD.

ENDCLASS.
