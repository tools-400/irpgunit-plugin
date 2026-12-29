# Contributing to iRPGUnit

iRPGUnit is an open source project, and every contribution is welcome: a bug report, a better help
page, a new assertion or a fix in the library or in the plug-in. This page describes how you can
help, how to set up the project and what to keep in mind so that your change can be merged quickly.

What iRPGUnit is for and how to install it is described in [README.md](README.md).

## How you can help

* **Report a bug or suggest a feature** as an
  [issue](https://github.com/tools-400/irpgunit-plugin/issues). For a bug, name the versions of
  iRPGUnit, RDi and IBM i, what you expected and what happened instead. A small test suite that
  shows the problem helps most.
* **Test a [beta version](https://tools-400.github.io/irpgunit/)** and report what you find.
* **Improve the help**, in English or German.
* **Change the library** on the IBM i: ILE RPG, CL and REXX.
* **Change the plug-in** for RDi: Java.

Open an issue before you start with a larger change, so that we can agree on the approach first. A
small fix needs no issue.

## Setup

You need RDi 9.6.0.13 or later. For changes of the library you also need an IBM i with release 7.3
or later, see [Preconditions](README.md#preconditions), and a library of your own on it.

1. Fork the repository on GitHub, clone your fork and create a branch from `main`.
2. Import the projects you want to change with **File > Import... > Existing Projects into
   Workspace**:

| Project | Content |
|---|---|
| `host/iRPGUnit` | the sources of the library `RPGUNIT`, an IBM i project |
| `eclipse/iRPGUnit Core Plugin` | the plug-in |
| `eclipse/iRPGUnit Spooled File Viewer Plugin` | the optional viewer for spooled files |
| `eclipse/iRPGUnit iSphere Integration Plugin` | requires the plug-in iSphere in RDi |
| `eclipse/iRPGUnit CMOne Integration Plugin` | requires the plug-in CMOne in RDi |
| `eclipse/iRPGUnit Help Plugin` | the help in English and German |
| `eclipse/iRPGUnit JUnit` | the unit tests of the plug-in |
| `eclipse/iRPGUnit Launches (RDi 9.x)` | the launch configurations; import only the project of your RDi version |

## RPG sources

### Formatting

The sources are formatted with [iRPGFormatter](https://tools-400.github.io/irpgformatter/). Its
settings belong to the project `host/iRPGUnit` and apply automatically, also when you save a source
in the editor. Do not change them in a pull request.

* Install a version of iRPGFormatter later than 2.2.0. Version 2.2.0 takes the indentation, the
  casing and the line length from the preferences of RDi instead of the project.
* Edit the files of the project. Source members that you open from **Remote Systems** are formatted
  with the settings of your workspace.
* Some sources have not been formatted yet. If saving reformats such a source, commit the formatting
  separately, before your change. Otherwise nobody finds your change in the diff.

These are the rules, in case you work without iRPGFormatter:

* Sources are fully free-form, start with `**free` and use blanks instead of tabs. A level is
  indented by 2 blanks.
* A line has at most 100 characters, because the source files have a record length of 112.
* Keywords, operation codes, built-in functions and special words are in lower case.
* The keywords of subfields and parameters are aligned; `const` and `value` come last.
* A blank follows the colon between parameters, none precedes it.
* Within a procedure it is `dcl-pi *n`, without an empty line before it, and `end-proc` without a
  name.
* Conditions are enclosed in parentheses.
* Compiler directives start in column 1. There are no comment lines without text.

```rpgle
**free
dcl-proc isEmpty export;
  dcl-pi *n ind;
    i_text   varchar(100) options(*varsize: *trim) const;
    i_length int(10) value;
  end-pi;

  if (i_length = 0 or i_text = '');
    return *on;
  endif;

  return *off;
end-proc;
```

### Coding

* Copy the header with description, copyright and compile command from an existing source of the
  same kind.
* The library is compiled for IBM i 7.3. Do not use anything that 7.3 with the PTFs of the
  [Preconditions](README.md#preconditions) does not support.
* Prototypes are in `QINCLUDE`, described in `///` comments, those of system APIs in `QSYSINC`.
* The test suites of all users depend on the prototypes in `QINCLUDE/TESTCASE`. Do not change or
  remove an existing procedure or parameter. A new procedure is exported in `QBND/RUTESTCASE.BND`
  with a new signature, unless the current one has not been released yet. Released signatures stay
  as they are.
* A new source member needs its text in `.ibmi` and an entry in `A_CRTPKG` and `A_METADATA` in
  `QBUILD`.

### Self-tests

iRPGUnit tests itself. A change of the library comes with a self-test that fails without the change.
The test suites are in `QUNITTEST` and are named like the tested module, e.g. `STRINGT` for
`STRING`; the test suites that they run as test data are in `QTESTCASES`. A new test suite needs a
script `MK...` and an entry in `QUNITTEST/MKUT` and `QBUILD/A_SELFTEST`.

Transfer the sources to a library of your own, e.g. `MYRPGUNIT`, never to the library that others
use. Then compile it and run the self-tests:

```text
ADDLIBLE LIB(MYRPGUNIT)
STRREXPRC SRCMBR(A_INSTALL) SRCFILE(MYRPGUNIT/QBUILD) PARM('INSTALL MYRPGUNIT LIST')
STRREXPRC SRCMBR(A_SELFTEST) SRCFILE(MYRPGUNIT/QBUILD) PARM('MYRPGUNIT')
```

## Java sources

* The plug-ins run in RDi 9.6, 9.8 and 9.9 and therefore use Java 8.
* Format the code with the formatter and clean-up profiles of
  [iSphere](https://github.com/rdi-open-source/isphere-plugin/tree/main/eclipse/iSphere%20Eclipse%20Setup/Preferences/Java/Code%20Style),
  which iRPGUnit uses, too.
* Texts of the user interface are in `messages.properties` and `messages_de.properties`. If you do
  not speak German, use the English text and say so in the pull request.
* Run the launch configurations `AllModelTests (iRPGUnit)`, `AllUserSpaceTests (iRPGUnit)` and
  `CheckNLSMessages (iRPGUnit)` of the project `iRPGUnit JUnit`. Tests that need dumps of the
  library are skipped. How to make the dumps is described in
  [dump-tools/README.md](eclipse/iRPGUnit%20JUnit/dump-tools/README.md).
* Try out your change in a test instance of RDi: `iRPGUnit (en)` or `iRPGUnit (de)`.

## AI agents

You may use an AI agent, e.g. Claude Code. The same rules apply, and you are responsible for the
result: submit only what you have read, understood and tested.

The optional plug-in [iAgentBridge](https://tools-400.github.io/iagentbridge/) lets the agent work
with your RDi. It can format the RPG sources with the settings of the project (`format_rpg`,
requires the feature *iRPGFormatter iAgentBridge*), clean up Java sources, run the unit tests and,
with *iAgentBridge UI*, check a dialog in the test instance.

## Help and documentation

A change that the user notices is described in the help:

* HTML pages in `eclipse/iRPGUnit Help Plugin`: English in `html`, German in `nl/de/html`. Add a new
  page to the table of contents in `toc` and `nl/de/toc`, too.
* Command parameters in the help panels of the commands in `QPNLGRP`.

## Pull requests

* **One pull request covers exactly one topic**: one bug fix or one improvement. Do not solve
  several problems or contribute several improvements at once, but open a separate pull request for
  each of them, from its own branch. The self-tests and the help of a change belong to its pull
  request.
* Open the pull request against `main`.
* A commit message is one English line that says what the commit changes, with the number of the
  issue, e.g.
  `Add skip() and the log messages logDebug(), logInfo() and logWarning(), with self-tests (#25)`.
* Describe what you changed and why, and how you tested it: the releases of IBM i and RDi and the
  result of the self-tests or unit tests.
* Leave out what is created for a release: version numbers, the save file `RPGUNIT.SAVF`, the manual
  (`.doc` and `.pdf`) and the update site.
* Do not submit names of real systems, users or customers, neither in sources nor in images.

We review every pull request and may ask for changes. Contributors are named on the page
[Contributors](https://tools-400.github.io/irpgunit/help/html/contributors/contributors.html) of the
help.

## License

With your pull request you agree that your contribution is published under the license of iRPGUnit,
the Common Public License 1.0, see [LICENSE](LICENSE). Submit only what you wrote yourself or what
may be published under this license, and name the origin of code of others.
