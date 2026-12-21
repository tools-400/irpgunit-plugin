# iRPGUnit

Unit Testing for RPG Developers on IBM i.

## Description

iRPGUnit is an open source plugin for RDi 9.6.0.13+. The plug-in provides unit tests for RPG and Cobol (experimental) on IBM i.

iRPGUnit is a fork of the RPGUnit project, providing enhancements and an Eclipse plug-in for running unit test from your IBM Rational Developer for i.

Further information about iRPGUnit is available on the [iRPGUnit Web Site](https://tools-400.github.io/irpgunit/).

Please refer to the [iRPGUnit Version History](<https://tools-400.github.io/irpgunit/files/iRPGUnit for RDi 9.6.0.13+.pdf>) document to find out which operating system release is required for installing the iRPGUnit library.

## Preconditions

iRPGUnit requires OS400 7.5 for the latest features. It can also be installed on 7.4 and 7.3 if the following PTFs have been installed:

**7.4**

* ILE RPG runtime: SI71537
* ILE RPG compiler: SI71536
* SQL Precompile support UTF-8 stream files: SI70941 (5770SS1), SI70942 and SI70943 (5770ST1)

**7.3**

* ILE RPG runtime: SI71535
* ILE RPG compiler: SI71534
* SQL Precompile support UTF-8 stream files: SI70935 (5770SS1), SI70936 and SI70937 (5770ST1)

If the PTFs have not been installed, the library must be recompiled to disable the latest features, such as assertEqual().

The SQL Precompile PTFs are required for compiling test suites from UTF-8 (Ccsid: 1208) source stream files.

## Features

* Test suites in source members or in UTF-8 stream files.
* Assertions for the common data types, e.g. assertEqual().
* Executes iRPGUnit test suites (service programs) from RDi
* Executes iRPGUnit test cases (procedures) from RDi
* Displays Unit Test results in a view.
* Displays Unit Test reports in an editor.
* Opens failed test programs with a simple mouse click.
* Skipping tests with `skip()`, also all tests of a suite from `setUpSuite`, and log messages with
  `logDebug()`, `logInfo()` and `logWarning()`, filtered by parameter `LOGLEVEL`.
* Test reports as XML files for Jenkins or VS Code. In Jenkins reports, `<skipped>` carries the message
  of `skip()` in the attribute `message`, which `QMISC/JUNIT.XSD`, a copy of the JUnit schema of
  Jenkins, does not declare.

## Installation

1. Select **Help > Install New Software...** in RDi.
2. Enter the update site `https://tools-400.github.io/irpgunit/update-site/eclipse/rdi8.0/` and select the features of iRPGUnit.
3. Finish the wizard and restart RDi.

Then install the RPGUnit library on the IBM i, see [Installation](https://tools-400.github.io/irpgunit/help/html/installation/installation.html) in the help.

## Usage

How to use iRPGUnit is described in the [help](https://tools-400.github.io/irpgunit/help/). It is part of the plug-in as well: **Help > Help Contents > iRPGUnit** in RDi.

## Credits

The iRPGUnit plug-in uses a fork of the [RPGUnit](https://sourceforge.net/projects/rpgunit/) library, which was started by Lacton back in September 2006.

Some bugs have been fixed and Mihael Schmidt at [RPG Next Gen](http://www.rpgnextgen.com/) added an interface to the IBM Rational Developer for i and started developing the iRPGUnit plug-in. I took over the project and widely enhanced the plug-in. Now the project is supported by Mihael and me.

## Liability

This software is free and provided without warranty. You use it at your own risk: test it with non-critical data first, and back up your data before you use it. The [license](LICENSE) applies in addition.

## See Also

* [iRPGUnit Update Site](https://github.com/tools-400/irpgunit)
