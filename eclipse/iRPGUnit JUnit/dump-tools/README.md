# Dumps of the result user space

The library writes the result of a test run into a user space, which the plug-in reads and parses.
A *dump* is a copy of such a user space in a file. Two things need dumps of the library:

* `LibraryDumpTest` in this project checks the parser and the builder of the other tests against
  them.
* The image scripts `view_*.json` of the help (`eclipse/iRPGUnit Help Plugin/image-scripts`) load
  them in the hidden fake mode of the plug-in.

The dumps are not committed: every developer of iRPGUnit has an IBM i and can make them there. They
belong into `testdata/userspace` of this project, which `.gitignore` excludes. Without them
`LibraryDumpTest` is skipped.

## The files

A dump is a pair of files: `<name>.bin` with the used part of the user space and
`<name>.properties` with the CCSID of its texts (`ccsid`), the library of the test suite
(`library`) and some information about the run, e.g. the equivalent `RUCALLTST` command
(`command`) and the settings `onFailure` and `logLevel`. The class `UserSpaceFile` of the plug-in
reads and writes them.

The plug-in writes such a pair for every test run that returns a result, when the preference **Save
results in folder** in the group **Debug** is checked: `<service program>.bin` and
`<service program>.properties`. Each run replaces the files of its test suite.

## Prerequisites

* A library of your own on the IBM i, in the examples `MYLIB`.
* The iRPGUnit library of the branch, in the examples `RPGUNIT`.
* For the dump of the old library only: the library 6.0.15.r, restored under a name of its own from
  `RPGUNIT.SAVF` of the [release v6.0.15.r](https://github.com/tools-400/irpgunit-plugin/releases/tag/v6.0.15.r),
  in the examples `RPGUNIT6`.
* The test instance `iRPGUnit (en)` of RDi with a connection to the IBM i. The system messages in a
  dump come in the language of the instance, and the images of the help need English ones.

## Compile the fixtures

1. Copy the fixtures into source files of your library: `TESTPGM23`, `TESTPGM28` to `TESTPGM31` and
   `TESTPGM33` (RPGLE) and `TESTPGM32` (CBLLE) of `host/iRPGUnit/QTESTCASES` into
   `MYLIB/QTESTCASES`, `RUPLUGINT2`, `RUPLUGINT3`, `RUPLUGINT5` and `RUPLUGINT8` of
   `host/iRPGUnit/QEXAMPLE` into `MYLIB/QEXAMPLE`. The tests check statement numbers, which are the
   sequence numbers of the members: number the lines 1.00, 2.00 and so on, as `CPYFRMSTMF` does.

   ```
   CRTSRCPF FILE(MYLIB/QTESTCASES) RCDLEN(112)
   CPYFRMSTMF FROMSTMF('<folder>/TESTPGM28.RPGLE') TOMBR('/QSYS.LIB/MYLIB.LIB/QTESTCASES.FILE/TESTPGM28.MBR') MBROPT(*REPLACE) STMFCCSID(1208)
   CHGPFM FILE(MYLIB/QTESTCASES) MBR(TESTPGM28) SRCTYPE(RPGLE)
   ```

2. Copy [logmany.rpgle](logmany.rpgle) into a folder of the IFS. Keep its name: the test expects a
   path that ends with `/logmany.rpgle`.
3. Compile the test suites into your library with the current library, `TESTPGM23` with the old
   one:

   ```
   ADDLIBLE LIB(RPGUNIT)
   RPGUNIT/RUCRTRPG TSTPGM(MYLIB/TESTPGM28) SRCFILE(MYLIB/QTESTCASES) SRCMBR(TESTPGM28)
   ...
   RPGUNIT/RUCRTCBL TSTPGM(MYLIB/TESTPGM32) SRCFILE(MYLIB/QTESTCASES) SRCMBR(TESTPGM32)
   RPGUNIT/RUCRTRPG TSTPGM(MYLIB/RUPLUGINT2) SRCFILE(MYLIB/QEXAMPLE) SRCMBR(RUPLUGINT2)
   ...
   RPGUNIT/RUCRTRPG TSTPGM(MYLIB/LOGMANY) SRCSTMF('<folder>/logmany.rpgle') TGTCCSID(*JOB)
   RMVLIBLE LIB(RPGUNIT)
   ADDLIBLE LIB(RPGUNIT6)
   RPGUNIT6/RUCRTRPG TSTPGM(MYLIB/TESTPGM23) SRCFILE(MYLIB/QTESTCASES) SRCMBR(TESTPGM23)
   ```

4. Create the job description `RPGUNIT` in your library, which the plug-in uses by default:

   ```
   CRTJOBD JOBD(MYLIB/RPGUNIT) INLLIBL(RPGUNIT MYLIB QGPL QTEMP)
   ```

`logmany.rpgle` is a fixture of `LibraryDumpTest` only and not part of the library. The test checks
the statement numbers 16 and 25, which are its line numbers. Therefore it has no header with
copyright and compile command, and it is not formatted with iRPGFormatter: both would move the
lines.

## Make the dumps

Set the preferences of iRPGUnit in the test instance:

* **Product library**: `RPGUNIT`.
* **Report detail**: `*ALL`. To change it, uncheck **Disable report** and check it again afterwards:
  with a report, the header of the user space holds the names of the system, the job and the user.
* **Disable XML stream file**: checked.
* **Library list** `*JOBD`, **Job description** `*DFT`.
* **Save results in folder**: checked, with a folder of your choice.

Run the test suites from **Remote Systems** with **Run RPGUnit Test** and copy the files of the
test suite from the folder into `testdata/userspace` under the name of the dump, before you run the
same test suite again:

| Dump | Test suite | Settings |
|---|---|---|
| `TESTPGM28_v7` | `TESTPGM28` | **Processing of assertions** `*ABORT`, **Log level** `*DEBUG` (the defaults) |
| `TESTPGM28-CONTINUE_v7` | `TESTPGM28` | **Processing of assertions** `*CONTINUE` |
| `TESTPGM28-INFO_v7` | `TESTPGM28` | **Log level** `*INFO` |
| `TESTPGM29_v7` to `TESTPGM33_v7` | `TESTPGM29` to `TESTPGM33` | defaults |
| `LOGMANY_v7` | `LOGMANY` | defaults |
| `RUPLUGINT2_v7`, `RUPLUGINT5_v7`, `RUPLUGINT8_v7` | `RUPLUGINT2`, `RUPLUGINT5`, `RUPLUGINT8` | defaults |
| `RUPLUGINT3_v7` | `RUPLUGINT3` | defaults; the run in which `testToggleOK_1` fails |
| `TESTPGM23-OLD_v6` | `TESTPGM23` | defaults; **Product library** `RPGUNIT6`, a job description whose library list contains `RPGUNIT6` instead of `RPGUNIT` |

* The test suites with the defaults can run together: select them all.
* `RUPLUGINT3` toggles two flags in a data area of its library with every run, so that
  `testToggleOK_1` and `testToggleOK_2` fail in turn. Run it again, until `testToggleOK_1` fails.
* The keys `onFailure` and `logLevel` of a `.properties` file tell which variant a dump is.
* Each name ends with `_v<n>`, `<n>` being the version of the user space, which `LibraryDumpTest`
  compares. It needs at least the ten dumps that it reads by name; it reads any other dump of the
  folder, too.
* `LibraryDumpTest` takes the libraries and the folder of `logmany.rpgle` from the dumps, so that
  any library and folder will do.
* From one run to the next, only the execution times of the test cases in the `.bin` file and the
  time of the run in the `.properties` file change.
* The dumps `TESTPGM28-P13_v7` and `RUPLUGINT3-TOGGLE2_v7` of older folders are not needed any
  more.

## Dumps for the images of the help

The image scripts `view_*.json` load `TESTPGM28`, `RUPLUGINT2`, `RUPLUGINT3`, `RUPLUGINT5` and
`RUPLUGINT8` without `_v7` from the folder of the hidden fake mode, see the description of
`view_skipped_1.json`. These are the names that the plug-in writes, so that the folder of **Save
results in folder** can serve as folder of the fake mode, if the last run of `TESTPGM28` had the
defaults and the last run of `RUPLUGINT3` is the one of the table. The steps of the scripts contain
the execution times of the dumps of 2026-12-21: with new dumps, record the steps again and update
the descriptions of the scripts.
