**FREE
// ==========================================================================
//  iRPGUnit SelfTest - Test EXTTST.
// ==========================================================================
//  Copyright (c) 2013-2025 iRPGUnit Project Team
//  All rights reserved. This program and the accompanying materials
//  are made available under the terms of the Common Public License v1.0
//  which accompanies this distribution, and is available at
//  http://www.eclipse.org/legal/cpl-v10.html
// ==========================================================================
// >>PRE-COMPILER<<
//   >>CRTCMD<<  RUCRTRPG TSTPGM(&LI/&OB) SRCFILE(&SL/&SF) SRCMBR(&SM);
//   >>IMPORTANT<<
//     >>PARM<<  BNDDIR(&LI/IRPGUNIT);
//     >>PARM<<  BNDSRVPGM(&LI/RUMEMMGR);
//     >>PARM<<  COPTION(*SRCSTMT *EVENTF);
//   >>END-IMPORTANT<<
//   >>EXECUTE<<
// >>END-PRE-COMPILER<<
// ==========================================================================
// *VSCODE Notices
// ---------------
// Test case 'testRuntimeError' ends different if executed with *CONTINUE!
//
// If executed with *ABORT, the test case is aborted on the second
// assertEqual(), hence there are 2 test case events.
// But if executed with *CONTINUE, the test case is aborted after the
// second assertEqual() on the runCmd() statement, so there are 3 test
// case events.
//
// *JENKINS Notices
// ================
//
// *ABORT and *CONTINUE
// --------------------
// Produces 1 test case per test case result, test case name: [testCase].
// 'Success' events are never added to the XML file.
// All failures of a test case are in one <failure> element.
// All errors of a test case and its failures are in one <error> element.
//
// Attributes not used for Jenkins XML:
//   testcase.attr_outcome
//   testCaseEvent.attr_outcome
//   testCaseEvent.failure.attr_name
//   testCaseEvent.failure.attr_line
// ==========================================================================

ctl-opt NoMain Option(*SrcStmt);

//----------------------------------------------------------------------
//   Imported Procedures
//----------------------------------------------------------------------

/include qinclude,ASSERT
/include qinclude,CALLSTACK
/include qinclude,MEMMGR
/include qinclude,XMLWRITER
/include qllist,llist_h
/include qinclude,IFSIO_H
/include qinclude,OBJECT
/include qinclude,PGMMSG
/include qinclude,SDS
/include qinclude,TESTCASE

/include qunittest,SAX_H
/include qsysinc,QCMDEXC

// Constants for the 'run' procedure.
dcl-c ERROR_EXPECTED *on;
dcl-c NO_ERROR *off;

// Exported name of a test procedure of fixture TESTPGM25 with characters,
// that must be escaped in XML.
dcl-c SPECIAL_TEST_CASE_NAME 'test_<&>"';

//_C_IFS_tmpnam -- Produce Temporary File Name for the IFS file system
dcl-c L_tmpnam 39;
dcl-pr ifs_tmpnam pointer extproc('_C_IFS_tmpnam');
  fileName char(40);
end-pr;

dcl-ds g_status qualified inz;
  tmpName varchar(L_tmpnam) inz;
end-ds;

//----------------------------------------------------------------------
//   Setup / Teardown
//----------------------------------------------------------------------

dcl-proc setup export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-s tmpName char(40);

  ifs_tmpnam(tmpName);

  g_status.tmpName = %str(%addr(tmpName));

end-proc;

dcl-proc teardown export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds st_stat likeds(statds) inz;
  dcl-s rc int(10);

  if (g_status.tmpName <> '');
    rc = stat(g_status.tmpName: st_stat);
    if (rc = 0);
      rc = unlink(g_status.tmpName);
    endif;
  endif;

end-proc;

//----------------------------------------------------------------------
// Tests the XML output of: *JENKINS1 / *ABORT
//----------------------------------------------------------------------
dcl-proc testJenkins1Abort export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testSuite likeds(saxTestSuite_t) inz;
  dcl-ds testCase likeds(saxTestCase_t) inz(*likeds);
  dcl-ds testCaseEvent likeds(saxAbstractTestCaseEvent_t) inz(*likeds);
  dcl-s msgTxt char(256);

  if (TestSuite_isDirty('TESTPGM23': 'QTEMP'));
    runCmd('RUCRTRPG TSTPGM(QTEMP/TESTPGM23) +
            SRCFILE(QTESTCASES) DLTSPLF(*YES)');
  endif;

  saveAssertStatus();

  run('RUCALLTST TSTPGM(QTEMP/TESTPGM23) ONFAILURE(*ABORT) '
      + ' XMLSTMF(''' + g_status.tmpName + ''') XMLTYPE(*JENKINS1)'
      : ERROR_EXPECTED: '*ESCAPE': msgTxt);

  restoreAssertStatus();

  testSuite = parseXml(g_status.tmpName);

  validateJenkinsAbort(testSuite);

  // Additional validations of 'testFailure'
  testCase = getTestcase(testSuite.testcases: 1);
  testCaseEvent = getTestCaseEvent(testCase.events: 1);
  assertEqual('testFailure (TESTPGM23->TESTPGM23:4400)': testCaseEvent.failure.elementText);

  // Additional validations of 'testRuntimeError'
  testCase = getTestcase(testSuite.testcases: 2);
  testCaseEvent = getTestCaseEvent(testCase.events: 1);
  assertEqual('testRuntimeError (TESTPGM23->TESTPGM23:6600)': testCaseEvent.failure.elementText);

  // Additional validations of 'Success'
  // not applicable

end-proc;

//----------------------------------------------------------------------
// Tests the XML output of: *JENKINS1 / *CONTINUE
//----------------------------------------------------------------------
dcl-proc testJenkins1Continue export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testSuite likeds(saxTestSuite_t) inz;
  dcl-ds testCase likeds(saxTestCase_t) inz(*likeds);
  dcl-ds testCaseEvent likeds(saxAbstractTestCaseEvent_t) inz(*likeds);
  dcl-s msgTxt char(256);

  if (TestSuite_isDirty('TESTPGM23': 'QTEMP'));
    runCmd('RUCRTRPG TSTPGM(QTEMP/TESTPGM23) +
            SRCFILE(QTESTCASES) DLTSPLF(*YES)');
  endif;

  saveAssertStatus();

  run('RUCALLTST TSTPGM(QTEMP/TESTPGM23) ONFAILURE(*CONTINUE) '
      + ' XMLSTMF(''' + g_status.tmpName + ''') XMLTYPE(*JENKINS1)'
      : ERROR_EXPECTED: '*ESCAPE': msgTxt);

  restoreAssertStatus();

  testSuite = parseXml(g_status.tmpName);

  validateJenkinsContinue(testSuite);

  // Additional validations of 'testFailure'
  testCase = getTestcase(testSuite.testcases: 1);
  testCaseEvent = getTestCaseEvent(testCase.events: 1);
  assertEqual('testFailure (TESTPGM23->TESTPGM23:4400)': testCaseEvent.failure.elementText);

  // Additional validations of 'testRuntimeError': the callstack of the
  // failure before the error
  testCase = getTestcase(testSuite.testcases: 2);
  testCaseEvent = getTestCaseEvent(testCase.events: 1);
  assertTextOrder(testCaseEvent.error.elementText
                  : 'testRuntimeError (TESTPGM23->TESTPGM23:6600)'
                  : '*N (QCMDEXC->*N:0277)');

  // Additional validations of 'Success'
  testCase = getTestcase(testSuite.testcases: 3);
  testCaseEvent = getTestCaseEvent(testCase.events: 1);
  assertEqual('testSuccess (TESTPGM23->TESTPGM23:9600)': testCaseEvent.failure.elementText);

end-proc;

//----------------------------------------------------------------------
// Tests the XML output of: *JENKINS2 / *ABORT
//----------------------------------------------------------------------
dcl-proc testJenkins2Abort export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testSuite likeds(saxTestSuite_t) inz;
  dcl-ds testCase likeds(saxTestCase_t) inz(*likeds);
  dcl-ds testCaseEvent likeds(saxAbstractTestCaseEvent_t) inz(*likeds);
  dcl-s msgTxt char(256);
  dcl-ds lines likeds(saxElementLines_t) Inz;

  if (TestSuite_isDirty('TESTPGM23': 'QTEMP'));
    runCmd('RUCRTRPG TSTPGM(QTEMP/TESTPGM23) +
            SRCFILE(QTESTCASES) DLTSPLF(*YES)');
  endif;

  saveAssertStatus();

  run('RUCALLTST TSTPGM(QTEMP/TESTPGM23) ONFAILURE(*ABORT) '
      + ' XMLSTMF(''' + g_status.tmpName + ''') XMLTYPE(*JENKINS2)'
      : ERROR_EXPECTED: '*ESCAPE': msgTxt);

  restoreAssertStatus();

  testSuite = parseXml(g_status.tmpName);

  validateJenkinsAbort(testSuite);

  // Additional validations of 'testFailure'
  testCase = getTestcase(testSuite.testcases: 1);
  testCaseEvent = getTestCaseEvent(testCase.events: 1);

  lines = SAX_getElementTextLines(testCaseEvent.failure.elementText);
  assertEqual(8: lines.size);
  assertEqual('Callstack:': lines.line(1));
  assertEqual('  testFailure (TESTPGM23->TESTPGM23:4400)': lines.line(2));
  assertEqual('': lines.line(3));
  assertEqual('Expected:': lines.line(4));
  assertEqual('  Donald Duck': lines.line(5));
  assertEqual('': lines.line(6));
  assertEqual('Actual:': lines.line(7));
  assertEqual('  Dagobert Duck': lines.line(8));

  // Additional validations of 'testRuntimeError'
  testCase = getTestcase(testSuite.testcases: 2);
  testCaseEvent = getTestCaseEvent(testCase.events: 1);

  lines = SAX_getElementTextLines(testCaseEvent.failure.elementText);
  assertEqual(8: lines.size);
  assertEqual('Callstack:': lines.line(1));
  assertEqual('  testRuntimeError (TESTPGM23->TESTPGM23:6600)': lines.line(2));
  assertEqual('': lines.line(3));
  assertEqual('Expected:': lines.line(4));
  assertEqual('  Daisy Duck': lines.line(5));
  assertEqual('': lines.line(6));
  assertEqual('Actual:': lines.line(7));
  assertEqual('  Gustav Gans': lines.line(8));

  // Additional validations of 'Success'
  // not applicable

end-proc;

//----------------------------------------------------------------------
// Tests the XML output of: *JENKINS2 / *CONTINUE
//----------------------------------------------------------------------
dcl-proc testJenkins2Continue export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testCase likeds(saxTestCase_t) inz(*likeds);
  dcl-ds testCaseEvent likeds(saxAbstractTestCaseEvent_t) inz(*likeds);
  dcl-ds testSuite likeds(saxTestSuite_t) inz;
  dcl-s msgTxt char(256);
  dcl-ds lines likeds(saxElementLines_t) Inz;

  if (TestSuite_isDirty('TESTPGM23': 'QTEMP'));
    runCmd('RUCRTRPG TSTPGM(QTEMP/TESTPGM23) +
            SRCFILE(QTESTCASES) DLTSPLF(*YES)');
  endif;

  saveAssertStatus();

  run('RUCALLTST TSTPGM(QTEMP/TESTPGM23) ONFAILURE(*CONTINUE) '
      + ' XMLSTMF(''' + g_status.tmpName + ''') XMLTYPE(*JENKINS2)'
      : ERROR_EXPECTED: '*ESCAPE': msgTxt);

  restoreAssertStatus();

  testSuite = parseXml(g_status.tmpName);

  validateJenkinsContinue(testSuite);

  // Additional validations of 'testFailure'
  testCase = getTestcase(testSuite.testcases: 1);
  testCaseEvent = getTestCaseEvent(testCase.events: 1);

  lines = SAX_getElementTextLines(testCaseEvent.failure.elementText);
  assertEqual(8: lines.size);
  assertEqual('Callstack:': lines.line(1));
  assertEqual('  testFailure (TESTPGM23->TESTPGM23:4400)': lines.line(2));
  assertEqual('': lines.line(3));
  assertEqual('Expected:': lines.line(4));
  assertEqual('  Donald Duck': lines.line(5));
  assertEqual('': lines.line(6));
  assertEqual('Actual:': lines.line(7));
  assertEqual('  Dagobert Duck': lines.line(8));

  // Additional validations of 'testRuntimeError': the callstack and the
  // values of the failure before the error
  testCase = getTestcase(testSuite.testcases: 2);
  testCaseEvent = getTestCaseEvent(testCase.events: 1);
  assertTextOrder(testCaseEvent.error.elementText
                  : 'testRuntimeError (TESTPGM23->TESTPGM23:6600)'
                  : 'Gustav Gans');
  assertTextOrder(testCaseEvent.error.elementText
                  : 'Gustav Gans'
                  : '*N (QCMDEXC->*N:0277)');

  // Additional validations of 'Success'
  testCase = getTestcase(testSuite.testcases: 3);
  testCaseEvent = getTestCaseEvent(testCase.events: 1);

  lines = SAX_getElementTextLines(testCaseEvent.failure.elementText);
  assertEqual(6: lines.size);
  assertEqual('Callstack:': lines.line(1));
  assertEqual('  testSuccess (TESTPGM23->TESTPGM23:9600)': lines.line(2));
  assertEqual('': lines.line(3));
  assertEqual('Diagnostic messages:': lines.line(4));
  assertEqual('  No ''expected'' value. Procedure assert() does not provide this information.'
             : lines.line(5));
  assertEqual('  No ''actual'' value. Procedure assert() does not provide this information.'
             : lines.line(6));

end-proc;

//----------------------------------------------------------------------
// Tests the XML output of: *VSCODE1 / *ABORT
//----------------------------------------------------------------------
dcl-proc testVSCode1Abort export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testSuite likeds(saxTestSuite_t) inz(*likeds);
  dcl-ds testCase likeds(saxTestCase_t) inz(*likeds);
  dcl-ds testCaseEvent likeds(saxAbstractTestCaseEvent_t) inz(*likeds);
  dcl-ds callstackEntry likeds(saxCallstackEntry_t) inz(*likeds);
  dcl-s msgTxt char(256);

  if (TestSuite_isDirty('TESTPGM23': 'QTEMP'));
    runCmd('RUCRTRPG TSTPGM(QTEMP/TESTPGM23) +
            SRCFILE(QTESTCASES) DLTSPLF(*YES)');
  endif;

  saveAssertStatus();

  run('RUCALLTST TSTPGM(QTEMP/TESTPGM23) ONFAILURE(*ABORT) '
      + ' XMLSTMF(''' + g_status.tmpName + ''') XMLTYPE(*VSCODE1)'
      : ERROR_EXPECTED: '*ESCAPE': msgTxt);

  restoreAssertStatus();

  testSuite = parseXml(g_status.tmpName);

  // Validate: Test Suite

  assertEqual('0': testSuite.attr_errors);
  assertEqual('2': testSuite.attr_failures);
  assert(testSuite.attr_hostname <> '');
  assertEqual('QTEMP/TESTPGM23': testSuite.attr_name);
  assertEqual('4': testSuite.attr_tests);
  assertEqual(4: testSuite.testcases.size);

  // Validate: Test Case #1: testFailure

  testCase = getTestcase(testSuite.testcases: 1);
  assertEqual('testFailure': testcase.attr_name);
  assertEqual('1': testcase.attr_assertions);
  assertEqual('TESTPGM23': testcase.attr_classname);
  assert(testcase.attr_time <> '');
  assertEqual('ms': testcase.attr_timeUnit);
  assertEqual('Failure': testcase.attr_outcome);

  testCaseEvent = getTestCaseEvent(testCase.events: 1);
//  assertEqual('Failure': testCaseEvent.attr_outcome);
  assertEqual('assertEqual_string': testCaseEvent.failure.attr_name);
  assertEqual('Expected ''Donald Duck'', but was ''Dagobert Duck''.'
              : testCaseEvent.failure.attr_message);
  assertEqual('4400': testCaseEvent.failure.attr_line);

  callstackEntry = getCallstackEntry(testCaseEvent.failure.callstack: 1);
  assertEqual('TESTPGM23': callstackEntry.attr_program);
  assertEqual('TESTPGM23': callstackEntry.attr_module);
  assertEqual('testFailure': callstackEntry.attr_procedure);
  assertEqual('4400': callstackEntry.attr_line);

  assertEqual(1: testcase.events.size);

  // Validate: Test Case #2: testRuntimeError

  testCase = getTestcase(testSuite.testcases: 2);
  assertEqual('testRuntimeError': testcase.attr_name);
  assertEqual('2': testcase.attr_assertions);
  assertEqual('TESTPGM23': testcase.attr_classname);
  assert(testcase.attr_time <> '');
  assertEqual('ms': testcase.attr_timeUnit);
  assertEqual('Failure': testcase.attr_outcome);

  testCaseEvent = getTestCaseEvent(testCase.events: 2);
//  assertEqual('Failure': testCaseEvent.attr_outcome);
  assertEqual('Expected ''Daisy Duck'', but was ''Gustav Gans''.'
              : testCaseEvent.failure.attr_message);
  assertEqual('6600': testCaseEvent.failure.attr_line);
  assertEqual('Daisy Duck': testCaseEvent.failure.expected.attr_value);
  assertEqual('string': testCaseEvent.failure.expected.attr_type);
  assertEqual('10': testCaseEvent.failure.expected.attr_length);
  assertEqual('10': testCaseEvent.failure.expected.attr_originalLength);
  assertEqual('Gustav Gans': testCaseEvent.failure.actual.attr_value);
  assertEqual('string': testCaseEvent.failure.actual.attr_type);
  assertEqual('11': testCaseEvent.failure.actual.attr_length);
  assertEqual('11': testCaseEvent.failure.actual.attr_originalLength);

  assertEqual(2: testcase.events.size);

  // Validate: Test Case #3: testSuccess

  testCase = getTestcase(testSuite.testcases: 3);
  assertEqual('testSuccess': testcase.attr_name);
  assertEqual('3': testcase.attr_assertions);
  assertEqual('TESTPGM23': testcase.attr_classname);
  assert(testcase.attr_time <> '');
  assertEqual('ms': testcase.attr_timeUnit);
  assertEqual('Success': testcase.attr_outcome);

  assertEqual(3: testcase.events.size);

  // Validate: Test Case #4: testWithoutAssertion

  validateVSCodeWithoutAssertion(getTestcase(testSuite.testcases: 4));

end-proc;

//----------------------------------------------------------------------
// Tests the XML output of: *VSCODE1 / *CONTINUE
//----------------------------------------------------------------------
dcl-proc testVSCode1Continue export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testSuite likeds(saxTestSuite_t) inz(*likeds);
  dcl-ds testCase likeds(saxTestCase_t) inz(*likeds);
  dcl-ds testCaseEvent likeds(saxAbstractTestCaseEvent_t) inz(*likeds);
  dcl-ds callstackEntry likeds(saxCallstackEntry_t) inz(*likeds);
  dcl-s msgTxt char(256);

  if (TestSuite_isDirty('TESTPGM23': 'QTEMP'));
    runCmd('RUCRTRPG TSTPGM(QTEMP/TESTPGM23) +
            SRCFILE(QTESTCASES) DLTSPLF(*YES)');
  endif;

  saveAssertStatus();

  run('RUCALLTST TSTPGM(QTEMP/TESTPGM23) ONFAILURE(*CONTINUE) '
      + ' XMLSTMF(''' + g_status.tmpName + ''') XMLTYPE(*VSCODE1)'
      : ERROR_EXPECTED: '*ESCAPE': msgTxt);

  restoreAssertStatus();

  testSuite = parseXml(g_status.tmpName);

  // Validate: Test Suite

  assertEqual('1': testSuite.attr_errors);
  assertEqual('2': testSuite.attr_failures);
  assert(testSuite.attr_hostname <> '');
  assertEqual('QTEMP/TESTPGM23': testSuite.attr_name);
  assertEqual('4': testSuite.attr_tests);
  assertEqual(4: testSuite.testcases.size);

  // Validate: Test Case #1: testFailure

  testCase = getTestcase(testSuite.testcases: 1);
  assertEqual('testFailure': testcase.attr_name);
  assertEqual('2': testcase.attr_assertions);
  assertEqual('TESTPGM23': testcase.attr_classname);
  assert(testcase.attr_time <> '');
  assertEqual('ms': testcase.attr_timeUnit);
  assertEqual('Failure': testcase.attr_outcome);

  testCaseEvent = getTestCaseEvent(testCase.events: 1);
//  assertEqual('Failure': testCaseEvent.attr_outcome);
  assertEqual('assertEqual_string': testCaseEvent.failure.attr_name);
  assertEqual('Expected ''Donald Duck'', but was ''Dagobert Duck''.'
              : testCaseEvent.failure.attr_message);
  assertEqual('4400': testCaseEvent.failure.attr_line);

  callstackEntry = getCallstackEntry(testCaseEvent.failure.callstack: 1);
  assertEqual('TESTPGM23': callstackEntry.attr_program);
  assertEqual('TESTPGM23': callstackEntry.attr_module);
  assertEqual('testFailure': callstackEntry.attr_procedure);
  assertEqual('4400': callstackEntry.attr_line);

  assertEqual(2: testcase.events.size);

  // Validate: Test Case #2: testRuntimeError

  testCase = getTestcase(testSuite.testcases: 2);
  assertEqual('testRuntimeError': testcase.attr_name);
  assertEqual('2': testcase.attr_assertions);
  assertEqual('TESTPGM23': testcase.attr_classname);
  assert(testcase.attr_time <> '');
  assertEqual('ms': testcase.attr_timeUnit);
  assertEqual('Error': testcase.attr_outcome);

  testCaseEvent = getTestCaseEvent(testCase.events: 1);
//  assertEqual('Success': testCaseEvent.attr_outcome);
  assertEqual('assertEqual_string': testCaseEvent.success.attr_name);
  assertEqual('6300': testCaseEvent.success.attr_line);
  assertEqual('Tick': testCaseEvent.success.expected.attr_value);
  assertEqual('string': testCaseEvent.success.expected.attr_type);
  assertEqual('4': testCaseEvent.success.expected.attr_length);
  assertEqual('4': testCaseEvent.success.expected.attr_originalLength);

  testCaseEvent = getTestCaseEvent(testCase.events: 2);
//  assertEqual('Failure': testCaseEvent.attr_outcome);
  assertEqual('assertEqual_string': testCaseEvent.failure.attr_name);
  assertEqual('Expected ''Daisy Duck'', but was ''Gustav Gans''.'
              : testCaseEvent.failure.attr_message);
  assertEqual('6600': testCaseEvent.failure.attr_line);
  assertEqual('Daisy Duck': testCaseEvent.failure.expected.attr_value);
  assertEqual('string': testCaseEvent.failure.expected.attr_type);
  assertEqual('10': testCaseEvent.failure.expected.attr_length);
  assertEqual('10': testCaseEvent.failure.expected.attr_originalLength);
  assertEqual('Gustav Gans': testCaseEvent.failure.actual.attr_value);
  assertEqual('string': testCaseEvent.failure.actual.attr_type);
  assertEqual('11': testCaseEvent.failure.actual.attr_length);
  assertEqual('11': testCaseEvent.failure.actual.attr_originalLength);

  testCaseEvent = getTestCaseEvent(testCase.events: 3);
//  assertEqual('Error': testCaseEvent.attr_outcome);
  assertEqual(getMsgText('CPF0006'): testCaseEvent.error.attr_message);
  assertEqual('CPF0006': testCaseEvent.error.attr_type);

  assertEqual(3: testcase.events.size);

  // Validate: Test Case #3: testSuccess

  testCase = getTestcase(testSuite.testcases: 3);
  assertEqual('testSuccess': testcase.attr_name);
  assertEqual('3': testcase.attr_assertions);
  assertEqual('TESTPGM23': testcase.attr_classname);
  assert(testcase.attr_time <> '');
  assertEqual('ms': testcase.attr_timeUnit);
  assertEqual('Failure': testcase.attr_outcome);

  assertEqual(3: testcase.events.size);

  // Validate: Test Case #4: testWithoutAssertion

  validateVSCodeWithoutAssertion(getTestcase(testSuite.testcases: 4));

end-proc;

//----------------------------------------------------------------------
// Tests the diagnostic messages of: *VSCODE1
// Only the 'expected' value is missing.
// No assertion produces this case as of today. Hence the XML file is
// written from a constructed test result.
//----------------------------------------------------------------------
dcl-proc testVSCode1DiagMsgNoExpectedValue export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testSuite likeds(saxTestSuite_t) inz(*likeds);
  dcl-ds testCase likeds(saxTestCase_t) inz(*likeds);
  dcl-ds testCaseEvent likeds(saxAbstractTestCaseEvent_t) inz(*likeds);

  testSuite = writeVSCodeFailure(*on: *off);

  testCase = getTestcase(testSuite.testcases: 1);
  testCaseEvent = getTestCaseEvent(testCase.events: 1);
  assertEqual('': testCaseEvent.failure.expected.attr_type);
  assertEqual('string': testCaseEvent.failure.actual.attr_type);
  assertEqual('Dagobert Duck': testCaseEvent.failure.actual.attr_value);

  assertEqual(1: testCaseEvent.failure.diagMsgs.size);
  assertEqual('No ''expected'' value. Procedure myAssert() does not provide this information.'
              : testCaseEvent.failure.diagMsgs.message(1));

end-proc;

//----------------------------------------------------------------------
// Tests the diagnostic messages of: *VSCODE1
// Only the 'actual' value is missing.
// No assertion produces this case as of today. Hence the XML file is
// written from a constructed test result.
//----------------------------------------------------------------------
dcl-proc testVSCode1DiagMsgNoActualValue export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testSuite likeds(saxTestSuite_t) inz(*likeds);
  dcl-ds testCase likeds(saxTestCase_t) inz(*likeds);
  dcl-ds testCaseEvent likeds(saxAbstractTestCaseEvent_t) inz(*likeds);

  testSuite = writeVSCodeFailure(*off: *on);

  testCase = getTestcase(testSuite.testcases: 1);
  testCaseEvent = getTestCaseEvent(testCase.events: 1);
  assertEqual('string': testCaseEvent.failure.expected.attr_type);
  assertEqual('Donald Duck': testCaseEvent.failure.expected.attr_value);
  assertEqual('': testCaseEvent.failure.actual.attr_type);

  assertEqual(1: testCaseEvent.failure.diagMsgs.size);
  assertEqual('No ''actual'' value. Procedure myAssert() does not provide this information.'
              : testCaseEvent.failure.diagMsgs.message(1));

end-proc;

//----------------------------------------------------------------------
// Tests the diagnostic messages of: *VSCODE1
// Both values are missing, e.g. assert() and fail().
//----------------------------------------------------------------------
dcl-proc testVSCode1DiagMsgNoValues export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testSuite likeds(saxTestSuite_t) inz(*likeds);
  dcl-ds testCase likeds(saxTestCase_t) inz(*likeds);
  dcl-ds testCaseEvent likeds(saxAbstractTestCaseEvent_t) inz(*likeds);

  testSuite = writeVSCodeFailure(*on: *on);

  testCase = getTestcase(testSuite.testcases: 1);
  testCaseEvent = getTestCaseEvent(testCase.events: 1);
  assertEqual('': testCaseEvent.failure.expected.attr_type);
  assertEqual('': testCaseEvent.failure.actual.attr_type);

  assertEqual(2: testCaseEvent.failure.diagMsgs.size);
  assertEqual('No ''expected'' value. Procedure myAssert() does not provide this information.'
              : testCaseEvent.failure.diagMsgs.message(1));
  assertEqual('No ''actual'' value. Procedure myAssert() does not provide this information.'
              : testCaseEvent.failure.diagMsgs.message(2));

end-proc;

//----------------------------------------------------------------------
// Tests the XML output of: *VSCODE1
// A value of more than 500 characters is written completely.
//----------------------------------------------------------------------
dcl-proc testVSCode1LongValue export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  runTestPgm25('testLongValue': '*VSCODE1': NO_ERROR);

  assert(isWellFormed(g_status.tmpName): 'The XML file is not well-formed.');
  assert(%scan(toUtf8('END_OF_LONG_VALUE'): readUtf8File(g_status.tmpName)) > 0
         : 'The end of the long value is missing in the XML file.');

end-proc;

//----------------------------------------------------------------------
// Tests the XML output of: *VSCODE1
// A long value with many characters, that must be escaped.
//----------------------------------------------------------------------
dcl-proc testVSCode1QuotedValue export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  runTestPgm25('testQuotedValue': '*VSCODE1': NO_ERROR);

  assert(isWellFormed(g_status.tmpName): 'The XML file is not well-formed.');

end-proc;

//----------------------------------------------------------------------
// Tests the XML output of: *JENKINS1
// A long failure message with many characters, that must be escaped.
//----------------------------------------------------------------------
dcl-proc testJenkins1QuotedMessage export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  runTestPgm25('testQuotedMessage': '*JENKINS1': ERROR_EXPECTED);

  assert(isWellFormed(g_status.tmpName): 'The XML file is not well-formed.');

end-proc;

//----------------------------------------------------------------------
// Tests the replacement variable <TSTPGM> of parameter XMLSTMF.
// The name of the test suite is inserted without trailing blanks.
//----------------------------------------------------------------------
dcl-proc testXmlStmfTstPgmVariable export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-s path varchar(64);
  dcl-s pathWithBlank varchar(64);

  path = g_status.tmpName + '_TESTPGM25.xml';
  pathWithBlank = g_status.tmpName + '_TESTPGM25 .xml';

  runTestPgm25('testLongValue': '*JENKINS1': NO_ERROR
               : g_status.tmpName + '_<TSTPGM>.xml');

  assert(access(path: F_OK) = 0: 'File ' + path + ' not found.');

on-exit;
  unlink(path);
  unlink(pathWithBlank);

end-proc;

//----------------------------------------------------------------------
// Tests the XML output of: *VSCODE1
// Control characters, that XML does not allow, e.g. of packed or binary
// fields compared with aEqual(), give a well-formed file.
//----------------------------------------------------------------------
dcl-proc testVSCode1ControlCharacters export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  writeFailureXml(XML_TYPE_VSCODE_1: *off: *off: 'A' + x'00' + 'B'
                  : 'C' + x'1F' + 'D': 'testDiagnosticMessages');

  assert(isWellFormed(g_status.tmpName): 'The XML file is not well-formed.');

end-proc;

//----------------------------------------------------------------------
// Tests the XML output of: *JENKINS2
// The end of a CDATA section (']]>') in a value does not end the CDATA
// section of the failure.
//----------------------------------------------------------------------
dcl-proc testJenkins2CDataEnd export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  writeFailureXml(XML_JENKINS_TYPE_2: *off: *off: '<![CDATA[x]]>': 'y'
                  : 'testDiagnosticMessages');

  assert(isWellFormed(g_status.tmpName): 'The XML file is not well-formed.');

end-proc;

//----------------------------------------------------------------------
// Tests the XML output of: *VSCODE1
// Characters, that must be escaped, in a procedure of the call stack,
// e.g. of a C++ operator.
//----------------------------------------------------------------------
dcl-proc testVSCode1CallstackEscaped export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-c PROC_NAME 'operator<<(Stream&, "x")';

  dcl-ds testSuite likeds(saxTestSuite_t) inz(*likeds);
  dcl-ds testCase likeds(saxTestCase_t) inz(*likeds);
  dcl-ds testCaseEvent likeds(saxAbstractTestCaseEvent_t) inz(*likeds);
  dcl-ds callstackEntry likeds(saxCallstackEntry_t) inz(*likeds);

  writeFailureXml(XML_TYPE_VSCODE_1: *off: *off: 'Donald Duck': 'Dagobert Duck'
                  : PROC_NAME);

  assert(isWellFormed(g_status.tmpName): 'The XML file is not well-formed.');

  testSuite = parseXml(g_status.tmpName);
  testCase = getTestcase(testSuite.testcases: 1);
  testCaseEvent = getTestCaseEvent(testCase.events: 1);
  callstackEntry = getCallstackEntry(testCaseEvent.failure.callstack: 1);
  assertEqual(PROC_NAME: callstackEntry.attr_procedure);

end-proc;

//----------------------------------------------------------------------
// Tests the XML output of: *JENKINS1 / *CONTINUE
// Two failed assertions of a test procedure are one <failure> element.
//----------------------------------------------------------------------
dcl-proc testJenkins1TwoFailures export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  assertTwoFailuresInOneElement('*JENKINS1');

end-proc;

//----------------------------------------------------------------------
// Tests the XML output of: *JENKINS2 / *CONTINUE
// Two failed assertions of a test procedure are one <failure> element.
//----------------------------------------------------------------------
dcl-proc testJenkins2TwoFailures export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  assertTwoFailuresInOneElement('*JENKINS2');

end-proc;

//----------------------------------------------------------------------
// Runs test procedure testTwoFailures of fixture TESTPGM25 with
// ONFAILURE(*CONTINUE) and checks, that both failures are in one
// <failure> element with the message of the first failure.
//----------------------------------------------------------------------
dcl-proc assertTwoFailuresInOneElement;
  dcl-pi *n extproc(*dclcase);
    xmlType varchar(10) const;
  end-pi;

  dcl-c FIRST_MESSAGE 'Expected ''First expected'', but was ''First actual''.';
  dcl-c SECOND_MESSAGE 'Expected ''Second expected'', but was ''Second actual''.';

  dcl-ds testSuite likeds(saxTestSuite_t) inz(*likeds);
  dcl-ds testCase likeds(saxTestCase_t) inz(*likeds);
  dcl-ds testCaseEvent likeds(saxAbstractTestCaseEvent_t) inz(*likeds);

  runTestPgm25('testTwoFailures': xmlType: ERROR_EXPECTED: g_status.tmpName: '*CONTINUE');

  assert(isWellFormed(g_status.tmpName): 'The XML file is not well-formed.');

  testSuite = parseXml(g_status.tmpName);
  assertEqual('1': testSuite.attr_tests);
  assertEqual('1': testSuite.attr_failures);
  assertEqual(1: testSuite.testcases.size);

  testCase = getTestcase(testSuite.testcases: 1);
  assertEqual('testTwoFailures': testCase.attr_name);
  assertEqual('2': testCase.attr_assertions);
  assertEqual(1: testCase.events.size);

  testCaseEvent = getTestCaseEvent(testCase.events: 1);
  assertEqual(FIRST_MESSAGE: testCaseEvent.failure.attr_message);
  assertTextOrder(testCaseEvent.failure.elementText: FIRST_MESSAGE: SECOND_MESSAGE);

end-proc;

//----------------------------------------------------------------------
// Tests the XML output of: *JENKINS1
// With TSTPRC the attribute 'tests' counts the <testcase> elements, that
// are written, like Jenkins does, not all test cases of the test suite.
//----------------------------------------------------------------------
dcl-proc testJenkins1TstPrcTests export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testSuite likeds(saxTestSuite_t) inz(*likeds);

  runTestPgm25('testLongValue': '*JENKINS1': NO_ERROR);

  testSuite = parseXml(g_status.tmpName);
  assertEqual('1': testSuite.attr_tests);
  assertEqual(1: testSuite.testcases.size);

end-proc;

//----------------------------------------------------------------------
// Tests the XML output of: *JENKINS1
// Characters, that must be escaped, in the name of a test procedure.
//----------------------------------------------------------------------
dcl-proc testJenkins1TestCaseNameEscaped export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  assertTestCaseNameEscaped('*JENKINS1');

end-proc;

//----------------------------------------------------------------------
// Tests the XML output of: *JENKINS2
// Characters, that must be escaped, in the name of a test procedure.
//----------------------------------------------------------------------
dcl-proc testJenkins2TestCaseNameEscaped export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  assertTestCaseNameEscaped('*JENKINS2');

end-proc;

//----------------------------------------------------------------------
// Tests the XML output of: *VSCODE1
// Characters, that must be escaped, in the name of a test procedure.
//----------------------------------------------------------------------
dcl-proc testVSCode1TestCaseNameEscaped export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  assertTestCaseNameEscaped('*VSCODE1');

end-proc;

//----------------------------------------------------------------------
// Tests the XML output of: *VSCODE2
// Characters, that must be escaped, in the name of a test procedure.
//----------------------------------------------------------------------
dcl-proc testVSCode2TestCaseNameEscaped export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  assertTestCaseNameEscaped('*VSCODE2');

end-proc;

//----------------------------------------------------------------------
// Runs the test procedure of fixture TESTPGM25, whose name has
// characters, that must be escaped, and checks, that the XML file is
// well-formed and has the name of the test procedure.
//----------------------------------------------------------------------
dcl-proc assertTestCaseNameEscaped;
  dcl-pi *n extproc(*dclcase);
    xmlType varchar(10) const;
  end-pi;

  dcl-ds testSuite likeds(saxTestSuite_t) inz(*likeds);
  dcl-ds testCase likeds(saxTestCase_t) inz(*likeds);

  // In quotes, because the name has special characters.
  runTestPgm25('''' + SPECIAL_TEST_CASE_NAME + '''': xmlType: ERROR_EXPECTED);

  assert(isWellFormed(g_status.tmpName): 'The XML file is not well-formed.');

  testSuite = parseXml(g_status.tmpName);
  testCase = getTestcase(testSuite.testcases: 1);
  assertEqual(SPECIAL_TEST_CASE_NAME: testCase.attr_name);

end-proc;

//----------------------------------------------------------------------
// Validates the test results of *JENKINS1 and *JENKINS2 (*ABORT)
//----------------------------------------------------------------------
dcl-proc validateJenkinsAbort;
  dcl-pi *n extproc(*dclcase);
    testSuite likeds(saxTestSuite_t);
  end-pi;

  dcl-ds testCase likeds(saxTestCase_t) inz(*likeds);
  dcl-ds testCaseEvent likeds(saxAbstractTestCaseEvent_t) inz(*likeds);

  // Validate: Test Suite

  assertEqual('0': testSuite.attr_errors);
  assertEqual('2': testSuite.attr_failures);
  assert(testSuite.attr_hostname <> '');
  assertEqual('QTEMP/TESTPGM23': testSuite.attr_name);
  assertEqual('4': testSuite.attr_tests);
  assertEqual(4: testSuite.testcases.size);

  // Validate: Test Case #1: testFailure

  testCase = getTestcase(testSuite.testcases: 1);
  assertEqual('testFailure': testcase.attr_name);
  assertEqual('1': testcase.attr_assertions);
  assertEqual('TESTPGM23': testcase.attr_classname);
  assert(testcase.attr_time <> '');
  assertEqual('s': testcase.attr_timeUnit);
  assertEqual('': testcase.attr_outcome);

  testCaseEvent = getTestCaseEvent(testCase.events: 1);
//  assertEqual('': testCaseEvent.attr_outcome);
  assertEqual('': testCaseEvent.failure.attr_name);
  assertEqual('Expected ''Donald Duck'', but was ''Dagobert Duck''.'
              : testCaseEvent.failure.attr_message);
  assertEqual('': testCaseEvent.failure.attr_line);

  assertEqual(0: testCaseEvent.failure.callstack.size);

  assertEqual(1: testcase.events.size);

  // Validate: Test Case #2: testRuntimeError

  testCase = getTestcase(testSuite.testcases: 2);
  assertEqual('testRuntimeError': testcase.attr_name);
  assertEqual('2': testcase.attr_assertions);
  assertEqual('TESTPGM23': testcase.attr_classname);
  assert(testcase.attr_time <> '');
  assertEqual('s': testcase.attr_timeUnit);
  assertEqual('': testcase.attr_outcome);

  testCaseEvent = getTestCaseEvent(testCase.events: 1);
//  assertEqual('': testCaseEvent.attr_outcome);
  assertEqual('Expected ''Daisy Duck'', but was ''Gustav Gans''.'
              : testCaseEvent.failure.attr_message);
  assertEqual('': testCaseEvent.failure.attr_line);

  assertEqual(*on: testCaseEvent.failure.expected.isNull);

  assertEqual(1: testcase.events.size);

  // Validate: Test Case #3: testSuccess

  testCase = getTestcase(testSuite.testcases: 3);
  assertEqual('testSuccess': testcase.attr_name);
  assertEqual('3': testcase.attr_assertions);
  assertEqual('TESTPGM23': testcase.attr_classname);
  assert(testcase.attr_time <> '');
  assertEqual('s': testcase.attr_timeUnit);
  assertEqual('': testcase.attr_outcome);

  assertEqual(0: testcase.events.size);

  // Validate: Test Case #4: testWithoutAssertion

  validateJenkinsWithoutAssertion(getTestcase(testSuite.testcases: 4));

end-proc;

//----------------------------------------------------------------------
// Validates the test results of *JENKINS1 and *JENKINS2 (*CONTINUE)
//----------------------------------------------------------------------
dcl-proc validateJenkinsContinue;
  dcl-pi *n extproc(*dclcase);
    testSuite likeds(saxTestSuite_t);
  end-pi;

  dcl-ds testCase likeds(saxTestCase_t) inz(*likeds);
  dcl-ds testCaseEvent likeds(saxAbstractTestCaseEvent_t) inz(*likeds);

  // Validate: Test Suite
  // One <testcase> per test procedure, also with ONFAILURE(*CONTINUE).

  assertEqual('1': testSuite.attr_errors);
  assertEqual('2': testSuite.attr_failures);
  assert(testSuite.attr_hostname <> '');
  assertEqual('QTEMP/TESTPGM23': testSuite.attr_name);
  assertEqual('4': testSuite.attr_tests);
  assertEqual(4: testSuite.testcases.size);

  // Validate: Test Case #1: testFailure

  testCase = getTestcase(testSuite.testcases: 1);
  assertEqual('testFailure': testcase.attr_name);
  assertEqual('2': testcase.attr_assertions);
  assertEqual('TESTPGM23': testcase.attr_classname);
  assert(testcase.attr_time <> '');
  assertEqual('s': testcase.attr_timeUnit);
  assertEqual('': testcase.attr_outcome);

  testCaseEvent = getTestCaseEvent(testCase.events: 1);
  assertEqual('': testCaseEvent.failure.attr_name);
  assertEqual('Expected ''Donald Duck'', but was ''Dagobert Duck''.'
              : testCaseEvent.failure.attr_message);
  assertEqual('': testCaseEvent.failure.attr_line);
  assertEqual(0: testCaseEvent.failure.callstack.size);

  assertEqual(1: testcase.events.size);

  // Validate: Test Case #2: testRuntimeError
  // One <error> element with the failure before the error.

  testCase = getTestcase(testSuite.testcases: 2);
  assertEqual('testRuntimeError': testcase.attr_name);
  assertEqual('2': testcase.attr_assertions);
  assertEqual('TESTPGM23': testcase.attr_classname);
  assert(testcase.attr_time <> '');
  assertEqual('s': testcase.attr_timeUnit);
  assertEqual('': testcase.attr_outcome);

  testCaseEvent = getTestCaseEvent(testCase.events: 1);
  assertEqual(getMsgText('CPF0006'): testCaseEvent.error.attr_message);
  assertEqual('CPF0006': testCaseEvent.error.attr_type);
  assertTextOrder(testCaseEvent.error.elementText
                  : 'Expected ''Daisy Duck'', but was ''Gustav Gans''.'
                  : getMsgText('CPF0006') + ' (CPF0006)');
  assertTextOrder(testCaseEvent.error.elementText
                  : getMsgText('CPF0006') + ' (CPF0006)'
                  : '*N (QCMDEXC->*N:0277)');

  assertEqual(1: testcase.events.size);

  // Validate: Test Case #3: testSuccess

  testCase = getTestcase(testSuite.testcases: 3);
  assertEqual('testSuccess': testcase.attr_name);
  assertEqual('3': testcase.attr_assertions);
  assertEqual('TESTPGM23': testcase.attr_classname);
  assert(testcase.attr_time <> '');
  assertEqual('s': testcase.attr_timeUnit);
  assertEqual('': testcase.attr_outcome);

  testCaseEvent = getTestCaseEvent(testCase.events: 1);
  assertEqual('Expected a failed assertion.': testCaseEvent.failure.attr_message);

  assertEqual(1: testcase.events.size);

  // Validate: Test Case #4: testWithoutAssertion

  validateJenkinsWithoutAssertion(getTestcase(testSuite.testcases: 4));

end-proc;

//----------------------------------------------------------------------
// Validates test case 'testWithoutAssertion' of *JENKINS1 and
// *JENKINS2 (*ABORT and *CONTINUE)
//----------------------------------------------------------------------
dcl-proc validateJenkinsWithoutAssertion;
  dcl-pi *n extproc(*dclcase);
    testCase likeds(saxTestCase_t) const;
  end-pi;

  assertEqual('testWithoutAssertion': testcase.attr_name);
  assertEqual('0': testcase.attr_assertions);
  assertEqual('TESTPGM23': testcase.attr_classname);
  assert(testcase.attr_time <> '');
  assertEqual('s': testcase.attr_timeUnit);
  assertEqual('': testcase.attr_outcome);

  assertEqual(0: testcase.events.size);

end-proc;

//----------------------------------------------------------------------
// Asserts, that a text contains 'first' and after it 'second'.
//----------------------------------------------------------------------
dcl-proc assertTextOrder;
  dcl-pi *n extproc(*dclcase);
    text   like(saxElementText_t) const;
    first  varchar(256) const;
    second varchar(256) const;
  end-pi;

  dcl-s firstPos int(10);

  firstPos = %scan(first: text);
  assert(firstPos > 0: 'Text not found: ' + first);
  assert(%scan(second: text: firstPos + %len(first)) > 0
         : 'Text not found after ''' + first + ''': ' + second);

end-proc;

//----------------------------------------------------------------------
// Validates test case 'testWithoutAssertion' of *VSCODE1
// (*ABORT and *CONTINUE)
//----------------------------------------------------------------------
dcl-proc validateVSCodeWithoutAssertion;
  dcl-pi *n extproc(*dclcase);
    testCase likeds(saxTestCase_t) const;
  end-pi;

  assertEqual('testWithoutAssertion': testcase.attr_name);
  assertEqual('0': testcase.attr_assertions);
  assertEqual('TESTPGM23': testcase.attr_classname);
  assert(testcase.attr_time <> '');
  assertEqual('ms': testcase.attr_timeUnit);
  assertEqual('Success': testcase.attr_outcome);

  assertEqual(0: testcase.events.size);

end-proc;

//----------------------------------------------------------------------
//   Helper Procedures
//----------------------------------------------------------------------

dcl-proc getTestcase;
  dcl-pi *n likeds(saxTestCase_t) extproc(*dclcase);
    testCases likeds(saxTestCases_t) const;
    index     int(10) const;
  end-pi;

  return testcases.testcase(index);

end-proc;

dcl-proc getTestCaseEvent;
  dcl-pi *n likeds(saxAbstractTestCaseEvent_t) extproc(*dclcase);
    testCaseEvents likeds(saxTestCaseEvents_t) const;
    index          int(10) const;
  end-pi;

  return testCaseEvents.testCaseEvent(index);

end-proc;

dcl-proc getCallstackEntry;
  dcl-pi *n likeds(saxCallstackEntry_t) extproc(*dclcase);
    callstack likeds(saxCallstack_t) const;
    index     int(10) const;
  end-pi;

  return callstack.stackEntry(index);

end-proc;

//----------------------------------------------------------------------
// Writes a *VSCODE1 XML file with 1 failed test case and returns the
// parsed XML file. The test case has 1 failure event, whose
// 'expected' or 'actual' value or both values can be missing.
//----------------------------------------------------------------------
dcl-proc writeVSCodeFailure;
  dcl-pi *n likeds(saxTestSuite_t) extproc(*dclcase);
    isNoExpectedValue ind const;
    isNoActualValue   ind const;
  end-pi;

  writeFailureXml(XML_TYPE_VSCODE_1: isNoExpectedValue: isNoActualValue
                  : 'Donald Duck': 'Dagobert Duck': 'testDiagnosticMessages');

  return parseXml(g_status.tmpName);

end-proc;

//----------------------------------------------------------------------
// Writes an XML file of type 'xmlType' with 1 failed test case. The
// test case has 1 failure event, whose 'expected' or 'actual' value or
// both values can be missing. The call stack has 1 entry with
// procedure 'procNm'.
//----------------------------------------------------------------------
dcl-proc writeFailureXml;
  dcl-pi *n extproc(*dclcase);
    xmlType           like(xmlType_t) const;
    isNoExpectedValue ind const;
    isNoActualValue   ind const;
    expectedValue     varchar(256) const;
    actualValue       varchar(256) const;
    procNm            varchar(256) const;
  end-pi;

  dcl-c DIAG_TEST_CASE_NAME 'testDiagnosticMessages';
  dcl-c DIAG_EVENTS_TEXT 'XMLSTMFT.hTestEvents';
  dcl-c DIAG_RESULTS_TEXT 'XMLSTMFT.testResults';
  dcl-c DIAG_CALLSTACK_TEXT 'XMLSTMFT.pCallstk';

  dcl-ds testSuite likeds(testSuite_t) inz;
  dcl-ds testSuiteResult likeds(testSuiteResult_t) inz;
  dcl-ds testCaseResult likeds(testCaseResult_t) inz;
  dcl-ds testEvent likeds(abstractTestEvent_t) inz(*likeds);
  dcl-ds callstkEnt likeds(callStkEnt_t) inz(*likeds);
  dcl-s pCallstk pointer;

  testSuite.qName.nm = 'TESTSUITE';
  testSuite.qName.lib = 'QTEMP';
  testSuite.testCasesCnt = 1;
  testSuite.testResults = MemMgr_createList(DIAG_RESULTS_TEXT);

  testCaseResult.outcome = TEST_CASE_FAILURE;
  testCaseResult.testName = DIAG_TEST_CASE_NAME;
  testCaseResult.assertCnt = 1;
  testCaseResult.lastFailureEvent = 1;
  testCaseResult.hTestEvents = MemMgr_createList(DIAG_EVENTS_TEXT);

  pCallstk = Callstack_alloc(1: DIAG_CALLSTACK_TEXT);
  callstkEnt.qStmt.qPgm = testSuite.qName;
  callstkEnt.qStmt.qMod = testSuite.qName;
  callstkEnt.qStmt.procNm = procNm;
  callstkEnt.qStmt.specNb = '100';
  Callstack_addEntry(pCallstk: callstkEnt);

  testEvent.failure.outcome = TEST_CASE_FAILURE;
  testEvent.failure.index = 1;
  testEvent.failure.assertProc = 'myAssert';
  testEvent.failure.msg = 'Assertion failed.';
  testEvent.failure.isConfirmed = *on;
  testEvent.failure.pCallstk = pCallstk;
  testEvent.failure.logExpected = crtLogValue(isNoExpectedValue: expectedValue);
  testEvent.failure.logActual = crtLogValue(isNoActualValue: actualValue);
  list_add(testCaseResult.hTestEvents: %addr(testEvent): %size(testEvent));

  list_add(testSuite.testResults: %addr(testCaseResult): %size(testCaseResult));

  testSuiteResult.runsCnt = 1;
  testSuiteResult.assertCnt = 1;
  testSuiteResult.failureCnt = 1;

  writeXmlFile(g_status.tmpName: testSuite: testSuite.qName: testSuiteResult
               : xmlType: ON_FAILURE_ABORT: *on);

on-exit;
  if (testCaseResult.hTestEvents <> *null);
    MemMgr_disposeList(testCaseResult.hTestEvents: DIAG_EVENTS_TEXT);
  endif;

  if (testSuite.testResults <> *null);
    MemMgr_disposeList(testSuite.testResults: DIAG_RESULTS_TEXT);
  endif;

  if (pCallstk <> *null);
    Callstack_dealloc(pCallstk: DIAG_CALLSTACK_TEXT);
  endif;

end-proc;

//----------------------------------------------------------------------
// Returns an 'expected' or 'actual' log value of type 'string'
// or an undefined log value.
//----------------------------------------------------------------------
dcl-proc crtLogValue;
  dcl-pi *n likeds(logValue_t) extproc(*dclcase);
    isNoValue ind const;
    value     varchar(256) const;
  end-pi;

  dcl-ds logValue likeds(logValue_t) inz(*likeds);

  if (isNoValue);
    logValue.type = DT_UNDEFINED;
  else;
    logValue.value = value;
    logValue.type = DT_STRING;
    logValue.length = %len(value);
    logValue.originalLength = %len(value);
  endif;

  return logValue;

end-proc;

dcl-proc run;
  dcl-pi *n extproc(*dclcase);
    cmd             varchar(32767) const;
    errorExpected   ind const options(*NoPass);
    msgType         char(10) const options(*NoPass);
    msgTxt          char(256) options(*NoPass);
  end-pi;


  if %parms >= 2 and errorExpected;
    callp(e) qcmdexc( cmd: %len(cmd) );
    assert( %error: 'Expected error missing');
  else;
    qcmdexc( cmd: %len(cmd) );
  endif;

  if %parms >= 4;
    msgTxt = rcvMsgTxt( msgType );
  endif;

end-proc;

//----------------------------------------------------------------------
// Returns the text of a message of QCPFMSG in the language of the
// system, without message data.
//----------------------------------------------------------------------
dcl-proc getMsgText;
  dcl-pi *n varchar(256) extproc(*dclcase);
    msgId char(7) const;
  end-pi;

  dcl-pr qmhrtvm extpgm('QMHRTVM');
    msgInfo         char(65535) options(*varsize);
    lenMsgInfo      int(10) const;
    format          char(8) const;
    msgId           char(7) const;
    qMsgF           char(20) const;
    rplData         char(1) const;
    lenRplData      int(10) const;
    rplSubstValues  char(10) const;
    rtnFmtCtl       char(10) const;
    errCode         char(8) const;
  end-pr;

  dcl-ds rtvm0100 qualified inz;
    bytesReturned   int(10);
    bytesAvailable  int(10);
    lenMsgReturned  int(10);
    lenMsgAvailable int(10);
    lenHlpReturned  int(10);
    lenHlpAvailable int(10);
    text            char(256);
  end-ds;

  // An error code of binary zeros returns errors as escape messages.
  qmhrtvm(rtvm0100: %size(rtvm0100): 'RTVM0100': msgId
          : 'QCPFMSG   *LIBL': '': 0: '*NO': '*NO': *loval);

  return %subst(rtvm0100.text: 1: %min(rtvm0100.lenMsgReturned: %size(rtvm0100.text)));

end-proc;

dcl-proc parseXml;
  dcl-pi *n likeds(saxTestSuite_t) extproc(*dclcase);
    path varchar(1024) options(*varsize);
  end-pi;

  dcl-ds testSuite likeds(saxTestSuite_t) inz;

  SAX_initialize();

  xml-sax %handler(SAX_CallbackHandler: testSuite) %XML(path: 'doc=file');

  return testSuite;

end-proc;

//----------------------------------------------------------------------
// Runs a test of fixture TESTPGM25 with RUCALLTST and writes the XML
// file 'xmlStmf' (default: g_status.tmpName), with parameter ONFAILURE,
// if 'onFailure' is passed.
//----------------------------------------------------------------------
dcl-proc runTestPgm25;
  dcl-pi *n extproc(*dclcase);
    testProc      varchar(32) const;
    xmlType       varchar(10) const;
    errorExpected ind const;
    xmlStmf       varchar(64) const options(*nopass);
    onFailure     varchar(10) const options(*nopass);
  end-pi;

  dcl-s cmd varchar(512);
  dcl-s msgTxt char(256);

  if (TestSuite_isDirty('TESTPGM25': 'QTEMP'));
    runCmd('RUCRTRPG TSTPGM(QTEMP/TESTPGM25) +
            SRCFILE(QTESTCASES) DLTSPLF(*YES)');
  endif;

  cmd = 'RUCALLTST TSTPGM(QTEMP/TESTPGM25) TSTPRC(' + testProc + ') +
         XMLTYPE(' + xmlType + ') XMLSTMF(''';
  if (%parms() >= %parmnum(xmlStmf));
    cmd += xmlStmf + ''')';
  else;
    cmd += g_status.tmpName + ''')';
  endif;
  if (%parms() >= %parmnum(onFailure));
    cmd += ' ONFAILURE(' + onFailure + ')';
  endif;

  saveAssertStatus();

  if (errorExpected);
    run(cmd: ERROR_EXPECTED: '*ESCAPE': msgTxt);
  else;
    run(cmd);
  endif;

on-exit;
  restoreAssertStatus();

end-proc;

//----------------------------------------------------------------------
// Returns *on, if the XML parser of RPG reads the file without error.
//----------------------------------------------------------------------
dcl-proc isWellFormed;
  dcl-pi *n ind extproc(*dclcase);
    path varchar(1024) const;
  end-pi;

  dcl-s isError char(1) inz(' ');

  monitor;
    xml-sax %handler(xmlCheckHandler: isError) %xml(path: 'doc=file');
  on-error;
    return *off;
  endmon;

  return (isError <> 'E');

end-proc;

//----------------------------------------------------------------------
// XML-SAX handler of isWellFormed(): remembers a parser error.
//----------------------------------------------------------------------
dcl-proc xmlCheckHandler;
  dcl-pi *n int(10) extproc(*dclcase);
    isError     char(1);
    event       int(10) value;
    pString     pointer value;
    stringLen   int(20) value;
    exceptionId int(10) value;
  end-pi;

  if (event = *XML_EXCEPTION);
    isError = 'E';
  endif;

  return 0;

end-proc;

//----------------------------------------------------------------------
// Returns the contents of a UTF-8 file as UTF-8 string.
//----------------------------------------------------------------------
dcl-proc readUtf8File;
  dcl-pi *n varchar(65535) ccsid(*utf8) extproc(*dclcase);
    path varchar(1024) const;
  end-pi;

  dcl-s buffer char(65535) ccsid(*utf8);
  dcl-s fd int(10);
  dcl-s len int(10);

  fd = open(path: O_RDONLY);
  if (fd < 0);
    fail('Could not open file ' + path + '.');
  endif;

  len = read(fd: %addr(buffer): %size(buffer));
  callp close(fd);

  if (len <= 0);
    return '';
  endif;

  return %subst(buffer: 1: len);

end-proc;

//----------------------------------------------------------------------
// Returns a given text as UTF-8 string, for searching in the
// contents of readUtf8File().
//----------------------------------------------------------------------
dcl-proc toUtf8;
  dcl-pi *n varchar(100) ccsid(*utf8) extproc(*dclcase);
    text varchar(100) const;
  end-pi;

  return text;

end-proc;
