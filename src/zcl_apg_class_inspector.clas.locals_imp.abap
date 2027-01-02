*"* use this source file for the definition and implementation of
*"* local helper classes, interface definitions and type
*"* declarations

"! Access to the runtime type information.
INTERFACE lif_type_information.
  "! Returns the descriptor of a type, unbound when the name is unknown.
  "! Raises CX_SY_RTTI_SYNTAX_ERROR when the class behind the name does not
  "! compile, and CX_SY_RTTI_TYPE_NOT_RELEASED when ABAP Cloud denies access.
  "! @parameter typename | Name to look up
  "! @parameter result   | Descriptor of the type
  METHODS describe
    IMPORTING typename      TYPE clike
    RETURNING VALUE(result) TYPE REF TO cl_abap_typedescr.
ENDINTERFACE.


"! Asks the system itself.
CLASS lcl_type_information DEFINITION FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES lif_type_information.
ENDCLASS.


CLASS lcl_type_information IMPLEMENTATION.

  METHOD lif_type_information~describe.
    cl_abap_typedescr=>describe_by_name(
          EXPORTING
            p_name         = typename
          RECEIVING
            p_descr_ref    = DATA(descriptor)
          EXCEPTIONS
            type_not_found = 1
            OTHERS         = 2 ).
    IF sy-subrc = 0.
      result = descriptor.
    ENDIF.
  ENDMETHOD.

ENDCLASS.


"! Finds classes by name and tells why a name cannot be used.
CLASS lcl_class_lookup DEFINITION FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    "! Returns a lookup that asks the system itself.
    "! @parameter result | Lookup for production use
    CLASS-METHODS create
      RETURNING VALUE(result) TYPE REF TO lcl_class_lookup.

    "! Creates the lookup on top of the given type information.
    "! @parameter type_information | Supplies the descriptors
    METHODS constructor
      IMPORTING type_information TYPE REF TO lif_type_information.

    "! Returns the class descriptor, or an unbound reference when the name
    "! does not refer to a class the framework can use.
    "! @parameter classname | Name to look up
    "! @parameter result    | Descriptor of the class
    METHODS describe
      IMPORTING classname     TYPE clike
      RETURNING VALUE(result) TYPE REF TO cl_abap_classdescr.

    "! Returns abap_true when the name exists but is not released.
    "! @parameter classname | Name to look up
    "! @parameter result    | abap_true when only the release is missing
    METHODS is_unreleased
      IMPORTING classname     TYPE clike
      RETURNING VALUE(result) TYPE abap_bool.

  PRIVATE SECTION.
    DATA type_information TYPE REF TO lif_type_information.
ENDCLASS.


CLASS lcl_class_lookup IMPLEMENTATION.

  METHOD create.
    result = NEW #( NEW lcl_type_information( ) ).
  ENDMETHOD.

  METHOD constructor.
    me->type_information = type_information.
  ENDMETHOD.

  METHOD describe.
    TRY.
        DATA(descriptor) = type_information->describe( classname ).
        IF descriptor IS NOT BOUND OR descriptor->kind <> cl_abap_typedescr=>kind_class.
          RETURN.
        ENDIF.

        result = CAST cl_abap_classdescr( descriptor ).
      " Fail closed: a class with a syntax error or without release is no more
      " usable than a missing one
      CATCH cx_sy_rtti_no_check ##NO_HANDLER.
    ENDTRY.
  ENDMETHOD.

  METHOD is_unreleased.
    TRY.
        type_information->describe( classname ).
      CATCH cx_sy_rtti_type_not_released.
        result = abap_true.
      " Any other lookup problem has nothing to do with the release
      CATCH cx_sy_rtti_no_check ##NO_HANDLER.
    ENDTRY.
  ENDMETHOD.

ENDCLASS.
