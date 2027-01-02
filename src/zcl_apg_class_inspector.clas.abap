"! <p class="shorttext synchronized" lang="EN">ABAP Point Gate class inspector</p>
"! Production implementation of {@link zif_apg_class_inspector} and the only
"! place in the framework that inspects the repository at runtime.
CLASS zcl_apg_class_inspector DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_apg_class_inspector.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcl_apg_class_inspector IMPLEMENTATION.

  METHOD zif_apg_class_inspector~is_class.
    result = xsdbool( lcl_class_lookup=>create( )->describe( classname ) IS BOUND ).
  ENDMETHOD.

  METHOD zif_apg_class_inspector~is_unreleased.
    result = lcl_class_lookup=>create( )->is_unreleased( classname ).
  ENDMETHOD.

  METHOD zif_apg_class_inspector~implements.
    DATA(class_descriptor) = lcl_class_lookup=>create( )->describe( classname ).
    IF class_descriptor IS NOT BOUND.
      RETURN.
    ENDIF.

    result = xsdbool( line_exists( class_descriptor->interfaces[ name = interface ] ) ).
  ENDMETHOD.

ENDCLASS.
