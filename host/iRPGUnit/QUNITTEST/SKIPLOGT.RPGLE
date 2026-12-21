**FREE
// ==========================================================================
//  iRPGUnit SelfTest - skip() and log messages.
// ==========================================================================
//  Copyright (c) 2026 iRPGUnit Project Team
//  All rights reserved. This program and the accompanying materials
//  are made available under the terms of the Common Public License v1.0
//  which accompanies this distribution, and is available at
//  http://www.eclipse.org/legal/cpl-v10.html
// ==========================================================================
// >>PRE-COMPILER<<
//   >>CRTCMD<<  RUCRTRPG TSTPGM(&LI/&OB) SRCFILE(&SL/&SF) SRCMBR(&SM);
//   >>IMPORTANT<<
//     >>PARM<<  BNDDIR(&LI/IRPGUNIT);
//     >>PARM<<  COPTION(*EVENTF);
//   >>END-IMPORTANT<<
//   >>EXECUTE<<
// >>END-PRE-COMPILER<<
// ==========================================================================
//  Runs the fixtures TESTPGM28 to TESTPGM34 with RUCALLTST (summary and
//  XML) and with RUPGMRMT (user space version 7), as the plug-in
//  does. The line numbers are the sequence numbers of the fixtures.
// ==========================================================================

ctl-opt NoMain Option(*SrcStmt);

//----------------------------------------------------------------------
//   Imported Procedures
//----------------------------------------------------------------------

/include qinclude,ASSERT
/include qinclude,TESTCASE
/include qinclude,IFSIO_H
/include qinclude,OBJECT
/include qinclude,PGMMSG
/include qinclude,STMF
/include qinclude,TYPES_H
/include qinclude,SDS
/include qinclude,USRSPC
/include qsysinc,QCMDEXC

//----------------------------------------------------------------------
//   Type Templates
//----------------------------------------------------------------------

// Layout of the user space as written by RMTRUNSRV.
dcl-ds header_t len(256) qualified template;
  length            int(10) pos(1);
  version           int(10) pos(5);
  numRuns           int(10) pos(29);
  numAsserts        int(10) pos(33);
  numFailures       int(10) pos(37);
  numErrors         int(10) pos(41);
  offsFirstTestCase int(10) pos(45);
  numTestCases      int(10) pos(49);
  numTestCasesRtn   int(10) pos(133);
  numSkipped        int(10) pos(155);
end-ds;

dcl-ds testCase_t len(38) qualified template;
  offsNextEntry          int(10) pos(1);
  seqNbr                 int(10) pos(5);
  outcome                char(1) pos(11);
  numAsserts             int(10) pos(13);
  offsTestCaseText       int(10) pos(25);
  lenTestCaseText        int(5)  pos(29);
  numTestCaseEvents      int(10) pos(31);
  offsFirstTestCaseEvent int(10) pos(35);
end-ds;

dcl-ds testCaseEvent_t len(46) qualified template;
  outcome          char(1) pos(1);
  logLevel         char(1) pos(2);
  offsNextEntry    int(10) pos(5);
  offsAssertProcNm int(10) pos(9);
  lenAssertProcNm  int(5)  pos(13);
  offsExcpMsg      int(10) pos(15);
  lenExcpMsg       int(5)  pos(19);
  offsSndInf       int(10) pos(21);
  offsRcvInf       int(10) pos(27);
  offsCallStkE     int(10) pos(33);
  numCallStkE      int(5)  pos(37);
end-ds;

// Sender and receiver of an error event: program, module, statement
// number and procedure name.
dcl-ds sender_t qualified template;
  qPgmModStmt char(50) pos(3);
  specNb char(10) pos(43);
  offsProcNm int(10) pos(53);
  lenProcNm int(5) pos(57);
end-ds;

// Statement number of a call stack entry.
dcl-ds callStkEntry_t qualified template;
  specNb char(10) pos(47);
end-ds;

//----------------------------------------------------------------------
//   Constants
//----------------------------------------------------------------------

dcl-c MISPLACED_SKIP 'skip() is only allowed in test procedures and setUpSuite';
dcl-c PARMS_13 13;
dcl-c PARMS_14 14;
dcl-c USER_SPACE 'SKIPLOGT';

//----------------------------------------------------------------------
//   Global Variables
//----------------------------------------------------------------------

// XML file of this job, so that parallel runs do not share it.
dcl-s g_xmlFile varchar(64);


//----------------------------------------------------------------------
//   Setup & Tear Down
//----------------------------------------------------------------------

dcl-proc setUpSuite export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-s fixture char(10);
  dcl-s i int(10);

  g_xmlFile = '/tmp/iRPGUnit_SKIPLOGT_' + %char(sds.nbr) + '.xml';

  for i = 28 to 34;
    fixture = 'TESTPGM' + %char(i);
    if (TestSuite_isDirty(fixture: 'QTEMP'));
      if (i = 32);
        runCmd('RUCRTCBL TSTPGM(QTEMP/' + %trim(fixture) + ') +
                SRCFILE(QTESTCASES) DLTSPLF(*YES)');
      else;
        runCmd('RUCRTRPG TSTPGM(QTEMP/' + %trim(fixture) + ') +
                SRCFILE(QTESTCASES) DLTSPLF(*YES)');
      endif;
    endif;
  endfor;

end-proc;


dcl-proc tearDown export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  monitor;
    runCmd('DLTUSRSPC USRSPC(QTEMP/' + USER_SPACE + ')');
  on-error;
    // Ignore errors
  endmon;

  monitor;
    runCmd('RMVLNK OBJLNK(''' + g_xmlFile + ''')');
  on-error;
    // Ignore errors
  endmon;

end-proc;

//----------------------------------------------------------------------
//   Tests: RUCALLTST
//----------------------------------------------------------------------

//----------------------------------------------------------------------
// The completion message counts the skipped test cases. A misplaced
// skip() is an error.
//----------------------------------------------------------------------
dcl-proc testCompletionMessages export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  aEqual('FAILURE. 5 test cases, 2 assertions, 1 failure, 0 error, 3 skipped.':
         runRucalltst('TESTPGM28 OUTPUT(*NONE)': '*ESCAPE'));

  aEqual('Success. 2 test cases, 1 assertion, 0 failure, 0 error, 1 skipped.':
         runRucalltst('TESTPGM32 OUTPUT(*NONE)': '*COMP'));

  aEqual('ERROR. 3 test cases, 2 assertions, 0 failure, 4 errors.':
         runRucalltst('TESTPGM31 OUTPUT(*NONE)': '*ESCAPE'));

  aEqual('ERROR. 1 test case, 1 assertion, 0 failure, 1 error.':
         runRucalltst('TESTPGM33 OUTPUT(*NONE)': '*ESCAPE'));

end-proc;


//----------------------------------------------------------------------
// *VSCODE2 writes <skipped> and <logMessage>.
//----------------------------------------------------------------------
dcl-proc testXmlVSCode2 export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-s xml varchar(65535);

  runRucalltst('TESTPGM28 OUTPUT(*NONE) XMLSTMF(''' + g_xmlFile + ''') +
                XMLTYPE(*VSCODE2)': '*ESCAPE');
  xml = readXml();

  assertContains(xml: 'skipped="3"');
  assertContains(xml: '<logMessage line="3700" level="debug" name="logDebug" +
                       message="Debug message"/>');
  assertContains(xml: '<skipped line="4000" name="skip" +
                       message="This test has been skipped on purpose"/>');
  assertContains(xml: 'outcome="Skipped" classname="TESTPGM28" name="test_skip"');

end-proc;


//----------------------------------------------------------------------
// *VSCODE1 writes a skip() as success.
//----------------------------------------------------------------------
dcl-proc testXmlVSCode1 export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-s xml varchar(65535);

  runRucalltst('TESTPGM28 OUTPUT(*NONE) XMLSTMF(''' + g_xmlFile + ''') +
                XMLTYPE(*VSCODE1)': '*ESCAPE');
  xml = readXml();

  assertContains(xml: '<success line="4000" name="skip">');
  assert(%scan('<skipped': xml) = 0: 'Unexpected element <skipped>.');
  assert(%scan('<logMessage': xml) = 0: 'Unexpected element <logMessage>.');

end-proc;


//----------------------------------------------------------------------
// *JENKINS2 writes <skipped> and the log messages in <system-out>.
//----------------------------------------------------------------------
dcl-proc testXmlJenkins2 export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-s xml varchar(65535);

  runRucalltst('TESTPGM28 OUTPUT(*NONE) XMLSTMF(''' + g_xmlFile + ''') +
                XMLTYPE(*JENKINS2)': '*ESCAPE');
  xml = readXml();

  assertContains(xml: 'skipped="3"');
  assertContains(xml: '<skipped message="This test has been skipped on purpose"/>');
  assertContains(xml: '<system-out>[DEBUG] Debug message (line 3700)');

end-proc;


//----------------------------------------------------------------------
// LOGLEVEL(*WARNING) writes only warnings and the log level as property.
//----------------------------------------------------------------------
dcl-proc testXmlLogLevelWarning export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-s xml varchar(65535);

  runRucalltst('TESTPGM28 OUTPUT(*NONE) XMLSTMF(''' + g_xmlFile + ''') +
                XMLTYPE(*VSCODE2) LOGLEVEL(*WARNING)': '*ESCAPE');
  xml = readXml();

  assert(%scan('level="debug"': xml) = 0: 'Unexpected debug message.');
  assert(%scan('level="info"': xml) = 0: 'Unexpected info message.');
  assertContains(xml: '<logMessage line="3900" level="warning" name="logWarning" +
                       message="Warning message"/>');
  assertContains(xml: '<property name="logLevel" value="*WARNING"/>');

end-proc;


//----------------------------------------------------------------------
// LOGLEVEL(*NONE) writes no log messages, but the skipped tests.
//----------------------------------------------------------------------
dcl-proc testXmlLogLevelNone export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-s xml varchar(65535);

  runRucalltst('TESTPGM28 OUTPUT(*NONE) XMLSTMF(''' + g_xmlFile + ''') +
                XMLTYPE(*JENKINS2) LOGLEVEL(*NONE)': '*ESCAPE');
  xml = readXml();

  assert(%scan('<system-out>': xml) = 0: 'Unexpected element <system-out>.');
  assertContains(xml: '<skipped message="This test has been skipped on purpose"/>');

end-proc;


//----------------------------------------------------------------------
// *JENKINS2 writes the two errors of test_runtimeError (TESTPGM31) into
// one <error> element of one <testcase>, with *ABORT and with *CONTINUE,
// because Jenkins shows only the first <error> of a <testcase>. The
// error of tearDownSuite is a <testcase> of its own, that the attribute
// 'tests' counts, like Jenkins does: 3 test cases plus tearDownSuite.
//----------------------------------------------------------------------
dcl-proc testXmlJenkins2Errors export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-s xml varchar(65535);
  dcl-s testCase varchar(65535);
  dcl-s onFailure varchar(10) dim(2);
  dcl-s i int(10);
  dcl-s startPos int(10);
  dcl-s endPos int(10);

  onFailure(1) = '*ABORT';
  onFailure(2) = '*CONTINUE';

  for i = 1 to %elem(onFailure);
    runRucalltst('TESTPGM31 OUTPUT(*NONE) XMLSTMF(''' + g_xmlFile + ''') +
                  XMLTYPE(*JENKINS2) ONFAILURE(' + onFailure(i) + ')': '*ESCAPE');
    xml = readXml();

    assertContains(xml: 'tests="4"');
    iEqual(4: countString(xml: '<testcase '));

    iEqual(1: countString(xml: 'name="test_runtimeError"'));
    startPos = %scan('name="test_runtimeError"': xml);
    endPos = %scan('</testcase>': xml: startPos);
    assert(startPos > 0 and endPos > startPos: 'No <testcase> test_runtimeError.');
    testCase = %subst(xml: startPos: endPos - startPos);
    iEqual(1: countString(testCase: '<error'));
    assertContains(testCase: 'type="MCH1211"');
    assertContains(testCase: 'test_runtimeError (TESTPGM31-&gt;TESTPGM31:8400)');
    assertContains(testCase: 'tearDown (TESTPGM31-&gt;TESTPGM31:3700)');
  endfor;

end-proc;

//----------------------------------------------------------------------
// *JENKINS2 with ONFAILURE(*CONTINUE):
// - the run time of a test case counts no log messages (TESTPGM34);
// - a skip() is no <testcase> of its own, when the test case is not
//   skipped: an error in tearDown (TESTPGM34), a failure before skip()
//   (TESTPGM28).
//----------------------------------------------------------------------
dcl-proc testXmlJenkins2Continue export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-s xml varchar(65535);
  dcl-s startPos int(10);
  dcl-s endPos int(10);
  dcl-s time packed(15: 3);

  runRucalltst('TESTPGM34 OUTPUT(*NONE) XMLSTMF(''' + g_xmlFile + ''') +
                XMLTYPE(*JENKINS2) ONFAILURE(*CONTINUE)': '*ESCAPE');
  xml = readXml();

  iEqual(1: countString(xml: 'name="test_skipThenError"'));

  startPos = %scan('name="test_logsWithDelay"': xml);
  assert(startPos > 0: 'No <testcase> test_logsWithDelay.');
  startPos = %scan('time="': xml: startPos) + %len('time="');
  endPos = %scan('"': xml: startPos);
  time = %dec(%subst(xml: startPos: endPos - startPos): 15: 3);
  assert(time >= 1: 'Run time of test_logsWithDelay must be at least 1 +
                     second, but is: ' + %char(time));

  runRucalltst('TESTPGM28 OUTPUT(*NONE) XMLSTMF(''' + g_xmlFile + ''') +
                XMLTYPE(*JENKINS2) ONFAILURE(*CONTINUE)': '*ESCAPE');
  xml = readXml();

  iEqual(3: countString(xml: '<skipped'));

end-proc;

//----------------------------------------------------------------------
// The attribute 'tests' counts no _reset procedures of a COBOL test
// suite, in all XML types.
//----------------------------------------------------------------------
dcl-proc testXmlCobolTests export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-s xml varchar(65535);
  dcl-s xmlType varchar(10) dim(4);
  dcl-s i int(10);

  xmlType(1) = '*JENKINS1';
  xmlType(2) = '*JENKINS2';
  xmlType(3) = '*VSCODE1';
  xmlType(4) = '*VSCODE2';

  for i = 1 to %elem(xmlType);
    runRucalltst('TESTPGM32 OUTPUT(*NONE) XMLSTMF(''' + g_xmlFile + ''') +
                  XMLTYPE(' + xmlType(i) + ')': '*COMP');
    xml = readXml();
    assertContains(xml: 'tests="2"');
  endfor;

end-proc;

//----------------------------------------------------------------------
//   Tests: RUPGMRMT
//----------------------------------------------------------------------

//----------------------------------------------------------------------
// Version 7: skip and log events in the order of the calls.
//----------------------------------------------------------------------
dcl-proc testUserSpaceV7 export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-s pUs pointer;
  dcl-ds header likeds(header_t) based(pUs);
  dcl-ds testCase likeds(testCase_t) based(pTestCase);

  pUs = runRupgmrmt('TESTPGM28': PARMS_14: LOG_LEVEL_DEBUG);

  iEqual(7: header.version);
  iEqual(5: header.numRuns);
  iEqual(1: header.numFailures);
  iEqual(0: header.numErrors);
  iEqual(3: header.numSkipped);

  pTestCase = getTestCase(pUs: 'test_skip');
  aEqual(TEST_CASE_SKIPPED: testCase.outcome);
  iEqual(4: testCase.numTestCaseEvents);
  assertEvent(pUs: pTestCase: 1: TEST_EVENT_LOG: LOG_EVENT_DEBUG: 'logDebug':
              'Debug message': '3700');
  assertEvent(pUs: pTestCase: 2: TEST_EVENT_LOG: LOG_EVENT_INFO: 'logInfo':
              'Checking the precondition': '3800');
  assertEvent(pUs: pTestCase: 3: TEST_EVENT_LOG: LOG_EVENT_WARNING: 'logWarning':
              'Warning message': '3900');
  assertEvent(pUs: pTestCase: 4: TEST_CASE_SKIPPED: ' ': 'skip':
              'This test has been skipped on purpose': '4000');

  pTestCase = getTestCase(pUs: 'test_skipNoMessage');
  aEqual(TEST_CASE_SKIPPED: testCase.outcome);
  assertEvent(pUs: pTestCase: 1: TEST_CASE_SKIPPED: ' ': 'skip': '': '5200');

  // Neither the log message in on-error nor the one after endmon.
  pTestCase = getTestCase(pUs: 'test_skipInMonitor');
  aEqual(TEST_CASE_SKIPPED: testCase.outcome);
  iEqual(1: testCase.numTestCaseEvents);
  assertEvent(pUs: pTestCase: 1: TEST_CASE_SKIPPED: ' ': 'skip': 'Skipped inside monitor': '7700');

  pTestCase = getTestCase(pUs: 'test_failureBeforeSkip');
  aEqual(TEST_CASE_FAILURE: testCase.outcome);

  pTestCase = getTestCase(pUs: 'test_successWithLogs');
  aEqual(TEST_CASE_SUCCESS: testCase.outcome);

end-proc;


//----------------------------------------------------------------------
// ONFAILURE(*CONTINUE): the skip() after a failure is kept.
//----------------------------------------------------------------------
dcl-proc testUserSpaceV7Continue export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-s pUs pointer;
  dcl-ds testCase likeds(testCase_t) based(pTestCase);

  pUs = runRupgmrmt('TESTPGM28': PARMS_14: LOG_LEVEL_DEBUG: ON_FAILURE_CONTINUE);

  pTestCase = getTestCase(pUs: 'test_failureBeforeSkip');
  aEqual(TEST_CASE_FAILURE: testCase.outcome);
  iEqual(3: testCase.numTestCaseEvents);
  assertEvent(pUs: pTestCase: 1: TEST_EVENT_LOG: LOG_EVENT_INFO: 'logInfo':
              'Before the failure': '6300');
  assertEvent(pUs: pTestCase: 2: TEST_CASE_FAILURE: ' ': 'assert': 'Failure before skip': '6400');
  assertEvent(pUs: pTestCase: 3: TEST_CASE_SKIPPED: ' ': 'skip': 'Skipped after a failure': '6500');

end-proc;


//----------------------------------------------------------------------
// LOGLEVEL(*INFO) leaves out the debug messages.
//----------------------------------------------------------------------
dcl-proc testUserSpaceV7LogLevelInfo export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-s pUs pointer;
  dcl-ds testCase likeds(testCase_t) based(pTestCase);

  pUs = runRupgmrmt('TESTPGM28': PARMS_14: LOG_LEVEL_INFO);

  pTestCase = getTestCase(pUs: 'test_skip');
  iEqual(3: testCase.numTestCaseEvents);
  assertEvent(pUs: pTestCase: 1: TEST_EVENT_LOG: LOG_EVENT_INFO: 'logInfo':
              'Checking the precondition': '3800');
  assertEvent(pUs: pTestCase: 3: TEST_CASE_SKIPPED: ' ': 'skip':
              'This test has been skipped on purpose': '4000');

end-proc;


//----------------------------------------------------------------------
// RUPGMRMT with 13 parameters, without the log level, writes version 7
// with all log events (*DEBUG).
//----------------------------------------------------------------------
dcl-proc testUserSpace13Parameters export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-s pUs pointer;
  dcl-ds header likeds(header_t) based(pUs);
  dcl-ds testCase likeds(testCase_t) based(pTestCase);

  pUs = runRupgmrmt('TESTPGM28': PARMS_13: LOG_LEVEL_DEBUG);

  iEqual(7: header.version);
  iEqual(3: header.numSkipped);

  pTestCase = getTestCase(pUs: 'test_skip');
  aEqual(TEST_CASE_SKIPPED: testCase.outcome);
  iEqual(4: testCase.numTestCaseEvents);
  assertEvent(pUs: pTestCase: 1: TEST_EVENT_LOG: LOG_EVENT_DEBUG: 'logDebug':
              'Debug message': '3700');

end-proc;


//----------------------------------------------------------------------
// skip() in setUpSuite skips all tests. The log messages of setUpSuite
// belong to the first, those of tearDownSuite to the last test case.
//----------------------------------------------------------------------
dcl-proc testSkipInSetUpSuite export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-s pUs pointer;
  dcl-ds header likeds(header_t) based(pUs);
  dcl-ds testCase likeds(testCase_t) based(pTestCase);

  pUs = runRupgmrmt('TESTPGM29': PARMS_14: LOG_LEVEL_DEBUG);

  iEqual(2: header.numSkipped);
  iEqual(0: header.numErrors);

  pTestCase = getTestCase(pUs: 'test_one');
  aEqual(TEST_CASE_SKIPPED: testCase.outcome);
  assertEvent(pUs: pTestCase: 1: TEST_EVENT_LOG: LOG_EVENT_INFO: 'logInfo':
              'Log message of setUpSuite': '3700');
  assertEvent(pUs: pTestCase: 2: TEST_CASE_SKIPPED: ' ': 'skip':
              'Test suite skipped in setUpSuite': '3800');

  pTestCase = getTestCase(pUs: 'test_two');
  aEqual(TEST_CASE_SKIPPED: testCase.outcome);
  assertEvent(pUs: pTestCase: 1: TEST_CASE_SKIPPED: ' ': 'skip':
              'Test suite skipped in setUpSuite': '3800');
  assertEvent(pUs: pTestCase: 2: TEST_EVENT_LOG: LOG_EVENT_INFO: 'logInfo':
              'Log message of tearDownSuite': '4900');

end-proc;


//----------------------------------------------------------------------
// skip() in setUp is an error of each test.
//----------------------------------------------------------------------
dcl-proc testSkipInSetUp export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-s pUs pointer;
  dcl-ds header likeds(header_t) based(pUs);
  dcl-ds testCase likeds(testCase_t) based(pTestCase);

  pUs = runRupgmrmt('TESTPGM30': PARMS_14: LOG_LEVEL_DEBUG);

  iEqual(2: header.numErrors);
  iEqual(0: header.numSkipped);

  pTestCase = getTestCase(pUs: 'test_one');
  aEqual(TEST_CASE_ERROR: testCase.outcome);
  iEqual(1: testCase.numTestCaseEvents);
  assertEvent(pUs: pTestCase: 1: TEST_CASE_ERROR: ' ': '': MISPLACED_SKIP: '3700');

  pTestCase = getTestCase(pUs: 'test_two');
  iEqual(1: testCase.numTestCaseEvents);
  assertEvent(pUs: pTestCase: 1: TEST_CASE_ERROR: ' ': '': MISPLACED_SKIP: '3700');

end-proc;


//----------------------------------------------------------------------
// skip() in tearDown and tearDownSuite is an error. A test with a
// runtime error gets a second error.
//----------------------------------------------------------------------
dcl-proc testSkipInTearDown export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-s pUs pointer;
  dcl-ds header likeds(header_t) based(pUs);
  dcl-ds testCase likeds(testCase_t) based(pTestCase);

  pUs = runRupgmrmt('TESTPGM31': PARMS_14: LOG_LEVEL_DEBUG);

  iEqual(3: header.numRuns);
  iEqual(4: header.numErrors);
  iEqual(4: header.numTestCasesRtn);

  pTestCase = getTestCase(pUs: 'test_success');
  aEqual(TEST_CASE_ERROR: testCase.outcome);
  iEqual(1: testCase.numTestCaseEvents);
  assertEvent(pUs: pTestCase: 1: TEST_CASE_ERROR: ' ': '': MISPLACED_SKIP: '3700');

  pTestCase = getTestCase(pUs: 'test_failure');
  aEqual(TEST_CASE_ERROR: testCase.outcome);
  iEqual(2: testCase.numTestCaseEvents);
  assertEvent(pUs: pTestCase: 2: TEST_CASE_ERROR: ' ': '': MISPLACED_SKIP: '3700');

  pTestCase = getTestCase(pUs: 'test_runtimeError');
  aEqual(TEST_CASE_ERROR: testCase.outcome);
  iEqual(2: testCase.numTestCaseEvents);
  assertEvent(pUs: pTestCase: 2: TEST_CASE_ERROR: ' ': '': MISPLACED_SKIP: '3700');

  pTestCase = getTestCase(pUs: 'tearDownSuite');
  aEqual(TEST_CASE_ERROR: testCase.outcome);
  iEqual(1: testCase.numTestCaseEvents);
  assertEvent(pUs: pTestCase: 1: TEST_CASE_ERROR: ' ': '': MISPLACED_SKIP: '4800');

end-proc;


//----------------------------------------------------------------------
// A misplaced skip() cannot be monitored: exactly one error, and
// neither the log message in on-error nor the one after endmon.
//----------------------------------------------------------------------
dcl-proc testSkipMonitoredInTearDown export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-s pUs pointer;
  dcl-ds header likeds(header_t) based(pUs);
  dcl-ds testCase likeds(testCase_t) based(pTestCase);

  pUs = runRupgmrmt('TESTPGM33': PARMS_14: LOG_LEVEL_DEBUG);

  iEqual(1: header.numErrors);

  pTestCase = getTestCase(pUs: 'test_one');
  aEqual(TEST_CASE_ERROR: testCase.outcome);
  iEqual(1: testCase.numTestCaseEvents);
  assertEvent(pUs: pTestCase: 1: TEST_CASE_ERROR: ' ': '': MISPLACED_SKIP: '3800');

end-proc;


//----------------------------------------------------------------------
// skip() and log messages in Cobol.
//----------------------------------------------------------------------
dcl-proc testCobol export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-s pUs pointer;
  dcl-ds header likeds(header_t) based(pUs);
  dcl-ds testCase likeds(testCase_t) based(pTestCase);

  pUs = runRupgmrmt('TESTPGM32': PARMS_14: LOG_LEVEL_DEBUG);

  // The _reset procedures of a COBOL test suite are no test cases.
  iEqual(2: header.numRuns);
  iEqual(2: header.numTestCases);
  iEqual(1: header.numSkipped);

  pTestCase = getTestCase(pUs: 'TEST_SKIP');
  aEqual(TEST_CASE_SKIPPED: testCase.outcome);
  // The sequence numbers have no gaps for the _reset procedures.
  iEqual(2: testCase.seqNbr);
  assertEvent(pUs: pTestCase: 1: TEST_EVENT_LOG: LOG_EVENT_INFO: 'logInfo':
              'Checking the precondition': '16');
  assertEvent(pUs: pTestCase: 2: TEST_CASE_SKIPPED: ' ': 'skip': 'Skipped in Cobol': '17');

  pTestCase = getTestCase(pUs: 'TEST_LOG');
  aEqual(TEST_CASE_SUCCESS: testCase.outcome);
  assertEvent(pUs: pTestCase: 1: TEST_EVENT_LOG: LOG_EVENT_DEBUG: 'logDebug':
              'Debug message': '16');
  assertEvent(pUs: pTestCase: 2: TEST_EVENT_LOG: LOG_EVENT_WARNING: 'logWarning':
              'Warning message': '18');

end-proc;

//----------------------------------------------------------------------
//   Helper Procedures
//----------------------------------------------------------------------

//----------------------------------------------------------------------
// Runs RUCALLTST and returns the text of the last message of the
// specified type.
//----------------------------------------------------------------------
dcl-proc runRucalltst;
  dcl-pi *n like(msgText_t) extproc(*dclcase);
    parms   varchar(1024) const;
    msgType char(10) const;
  end-pi;

  dcl-s cmd varchar(1100);
  dcl-s isError ind;

  cmd = 'RUCALLTST ' + parms;

  // The nested run must not change the status of this test.
  saveAssertStatus();
  callp(e) qcmdexc(cmd: %len(cmd));
  isError = %error;
  restoreAssertStatus();

  if (msgType = '*ESCAPE');
    assert(isError: 'Expected error missing: ' + cmd);
  else;
    assert(not isError: 'Unexpected error: ' + cmd);
  endif;

  return rcvMsgTxt(msgType);

end-proc;


//----------------------------------------------------------------------
// Runs a fixture of QTEMP with RUPGMRMT and returns a pointer to the
// user space.
// PARMS_13 calls RUPGMRMT with 13 parameters, PARMS_14 also passes the
// log level.
//----------------------------------------------------------------------
dcl-proc runRupgmrmt;
  dcl-pi *n pointer extproc(*dclcase);
    fixture   char(10) const;
    parms     int(10) const;
    logLevel  like(logLevel_t) const;
    onFailure like(onFailure_t) const options(*nopass);
  end-pi;

  dcl-pr RUPGMRMT extpgm('RUPGMRMT');
    rc        int(10);
    qUsrSpc   likeds(object_t) const;
    qSuite    likeds(object_t) const;
    procs     likeds(procNms_t) const;
    order     like(order_t) const;
    detail    like(detail_t) const;
    output    like(output_t) const;
    libl      likeds(libl_t) const;
    qJobD     likeds(object_t) const;
    rclRsc    like(rclrsc_t) const;
    xmlStmf   like(stmf_fl_t) const;
    xmlType   like(xmlType_t) const;
    onFailure like(onFailure_t) const;
    logLevel  like(logLevel_t) const options(*nopass);
  end-pr;

  dcl-pr QUSPTRUS extpgm('QUSPTRUS');
    qUsrSpc likeds(object_t) const;
    pUsrSpc pointer;
  end-pr;

  dcl-s rc int(10);
  dcl-s pUsrSpc pointer;
  dcl-ds qUsrSpc likeds(object_t) inz;
  dcl-ds qSuite likeds(object_t) inz;
  dcl-ds procs likeds(procNms_t) inz;
  dcl-ds libl likeds(libl_t) inz;
  dcl-ds qJobD likeds(object_t) inz;
  dcl-s tOnFailure like(onFailure_t) inz(ON_FAILURE_ABORT);

  if (%parms() >= %parmnum(onFailure));
    tOnFailure = onFailure;
  endif;

  qUsrSpc.nm = USER_SPACE;
  qUsrSpc.lib = 'QTEMP';
  crtUsrSpc(qUsrSpc: 'iRPGUnit SelfTest - User Space of SKIPLOGT');

  qSuite.nm = fixture;
  qSuite.lib = 'QTEMP';
  procs.nume = 1;
  procs.name(1) = TSTPRC_ALL;
  libl.nume = 1;
  libl.lib(1) = LIBRARY_LIST_CURRENT;
  qJobD.nm = JOBD_DEFAULT;

  // The nested run must not change the status of this test.
  saveAssertStatus();
  monitor;
    if (parms = PARMS_13);
      RUPGMRMT(rc: qUsrSpc: qSuite: procs: ORDER_API: DETAIL_ALL: OUTPUT_NONE: libl: qJobD
               : RCLRSC_NO: '': XML_JENKINS_TYPE_2: tOnFailure);
    else;
      RUPGMRMT(rc: qUsrSpc: qSuite: procs: ORDER_API: DETAIL_ALL: OUTPUT_NONE: libl: qJobD
               : RCLRSC_NO: '': XML_JENKINS_TYPE_2: tOnFailure: logLevel);
    endif;
  on-error;
    restoreAssertStatus();
    fail('RUPGMRMT failed for ' + %trim(fixture) + '.');
  endmon;
  restoreAssertStatus();

  QUSPTRUS(qUsrSpc: pUsrSpc);

  return pUsrSpc;

end-proc;


//----------------------------------------------------------------------
// Returns a pointer to the test case with the specified name.
//----------------------------------------------------------------------
dcl-proc getTestCase;
  dcl-pi *n pointer extproc(*dclcase);
    pUs  pointer const;
    name varchar(256) const;
  end-pi;

  dcl-ds header likeds(header_t) based(pUs);
  dcl-ds testCase likeds(testCase_t) based(pTestCase);
  dcl-s i int(10);

  pTestCase = pUs + header.offsFirstTestCase;
  for i = 1 to header.numTestCasesRtn;
    if (getString(pUs: testCase.offsTestCaseText: testCase.lenTestCaseText) = name);
      return pTestCase;
    endif;
    pTestCase = pUs + testCase.offsNextEntry;
  endfor;

  fail('Test case not found: ' + name);
  return *null;

end-proc;


//----------------------------------------------------------------------
// Checks the n-th event of a test case. The statement number is the one
// of the first call stack entry, for an error the one of the sender.
//----------------------------------------------------------------------
dcl-proc assertEvent;
  dcl-pi *n extproc(*dclcase);
    pUs       pointer const;
    pTestCase pointer const;
    eventNbr  int(10) const;
    outcome   char(1) const;
    logLevel  char(1) const;
    procNm    varchar(256) const;
    msg       varchar(256) const;
    specNb    varchar(10) const;
  end-pi;

  dcl-ds testCase likeds(testCase_t) based(pTestCase);
  dcl-ds event likeds(testCaseEvent_t) based(pEvent);
  dcl-ds sender likeds(sender_t) based(pSender);
  dcl-ds receiver likeds(sender_t) based(pReceiver);
  dcl-ds callStkEntry likeds(callStkEntry_t) based(pCallStkEntry);
  dcl-s i int(10);

  assert(testCase.numTestCaseEvents >= eventNbr: 'Event ' + %char(eventNbr) + ' not found.');

  pEvent = pUs + testCase.offsFirstTestCaseEvent;
  for i = 2 to eventNbr;
    pEvent = pUs + event.offsNextEntry;
  endfor;

  aEqual(outcome: event.outcome);
  // The level is defined for log events only (SPEC 5).
  if (outcome = TEST_EVENT_LOG);
    aEqual(logLevel: event.logLevel);
  endif;
  aEqual(msg: getString(pUs: event.offsExcpMsg: event.lenExcpMsg));

  if (outcome = TEST_CASE_ERROR);
    pSender = pUs + event.offsSndInf;
    aEqual(specNb: %trim(sender.specNb));
    // The receiver is the same statement: the plug-in shows it.
    pReceiver = pUs + event.offsRcvInf;
    aEqual(sender.qPgmModStmt: receiver.qPgmModStmt);
    aEqual(getString(pUs: sender.offsProcNm: sender.lenProcNm):
           getString(pUs: receiver.offsProcNm: receiver.lenProcNm));
  else;
    aEqual(procNm: getString(pUs: event.offsAssertProcNm: event.lenAssertProcNm));
    assert(event.numCallStkE > 0: 'Event ' + %char(eventNbr) + ' has no call stack.');
    pCallStkEntry = pUs + event.offsCallStkE;
    aEqual(specNb: %trim(callStkEntry.specNb));
  endif;

end-proc;


//----------------------------------------------------------------------
// Checks, that an XML document contains a text.
//----------------------------------------------------------------------
dcl-proc assertContains;
  dcl-pi *n extproc(*dclcase);
    xml  varchar(65535) const;
    text varchar(256) const;
  end-pi;

  assert(%scan(text: xml) > 0: 'Text not found in XML: ' + text);

end-proc;


//----------------------------------------------------------------------
// Returns the XML file, converted to the CCSID of the job.
//----------------------------------------------------------------------
dcl-proc readXml;
  dcl-pi *n varchar(65535) extproc(*dclcase);
  end-pi;

  dcl-s buffer char(65535) ccsid(*utf8);
  dcl-s fd int(10);
  dcl-s len int(10);

  assert(Stmf_exists(g_xmlFile): 'XML file not created: ' + g_xmlFile);
  fd = open(g_xmlFile: O_RDONLY);
  assert(fd >= 0: 'Could not open ' + g_xmlFile);
  len = read(fd: %addr(buffer): %size(buffer));
  callp close(fd);
  assert(len > 0 and len < %size(buffer): 'Could not read ' + g_xmlFile);

  return %subst(buffer: 1: len);

end-proc;


//----------------------------------------------------------------------
// Returns a string of the user space.
//----------------------------------------------------------------------
dcl-proc getString;
  dcl-pi *n varchar(1024) extproc(*dclcase);
    pUs    pointer const;
    offset int(10) const;
    length int(10) const;
  end-pi;

  dcl-s data char(1024) based(pData);

  if (offset <= 0 or length <= 0);
    return '';
  endif;

  pData = pUs + offset;

  return %subst(data: 1: length);

end-proc;


//----------------------------------------------------------------------
// Returns how often a string occurs in a text.
//----------------------------------------------------------------------
dcl-proc countString;
  dcl-pi *n int(10) extproc(*dclcase);
    text   varchar(65535) const;
    string varchar(256) const;
  end-pi;

  dcl-s count int(10);
  dcl-s pos int(10);

  pos = %scan(string: text);
  dow (pos > 0);
    count += 1;
    if (pos + %len(string) > %len(text));
      leave;
    endif;
    pos = %scan(string: text: pos + %len(string));
  enddo;

  return count;

end-proc;
