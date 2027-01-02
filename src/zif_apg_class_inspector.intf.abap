"! <p class="shorttext synchronized" lang="EN">ABAP Point Gate class inspector</p>
"! Answers what a class name refers to. The implementing class owns the
"! runtime type information, so the validations that check handler and
"! toggle classes can be tested without real repository objects.
INTERFACE zif_apg_class_inspector
  PUBLIC.

  CONSTANTS:
    "! Interfaces a configured class has to implement
    BEGIN OF interface,
      handler TYPE abap_classname VALUE 'ZIF_APG_HANDLER',
      toggle  TYPE abap_classname VALUE 'ZIF_APG_ACTIVATION_TOGGLE',
    END OF interface.

  "! Returns abap_true when the name refers to a global class the framework can
  "! use. An interface, an unknown name, a class with a syntax error and a class
  "! that is not released for ABAP Cloud yield abap_false.
  "! @parameter classname | Name to look up
  "! @parameter result    | abap_true when the name is a usable class
  METHODS is_class
    IMPORTING classname     TYPE clike
    RETURNING VALUE(result) TYPE abap_bool.

  "! Returns abap_true when the name exists, but ABAP Cloud denies the framework
  "! access to it. That happens to a class in another software component that is
  "! not released. Optional for implementing classes, the default is abap_false.
  "! @parameter classname | Name to look up
  "! @parameter result    | abap_true when only the missing release is the problem
  METHODS is_unreleased DEFAULT IGNORE
    IMPORTING classname     TYPE clike
    RETURNING VALUE(result) TYPE abap_bool.

  "! Returns abap_true when the class implements the given interface.
  "! A class that does not exist yields abap_false.
  "! @parameter classname | Name of the class
  "! @parameter interface | Interface the class is expected to implement
  "! @parameter result    | abap_true when the class implements the interface
  METHODS implements
    IMPORTING classname     TYPE clike
              interface     TYPE abap_classname
    RETURNING VALUE(result) TYPE abap_bool.

ENDINTERFACE.
