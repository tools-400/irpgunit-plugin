**free
// ==========================================================================
//  iRPGUnit - Jenkins File Writer.
// ==========================================================================
//  Copyright (c) 2013-2025 iRPGUnit Project Team
//  All rights reserved. This program and the accompanying materials
//  are made available under the terms of the Common Public License v1.0
//  which accompanies this distribution, and is available at
//  http://www.eclipse.org/legal/cpl-v10.html
// ==========================================================================
// >>PRE-COMPILER<<
//   >>CRTCMD<<  CRTRPGMOD MODULE(&LI/&OB) SRCFILE(&SL/&SF) SRCMBR(&SM);
//   >>IMPORTANT<<
//     >>PARM<<  OPTION(*EVENTF);
//     >>PARM<<  DBGVIEW(*LIST);
//   >>END-IMPORTANT<<
//   >>EXECUTE<<
// >>END-PRE-COMPILER<<
// ==========================================================================

ctl-opt decedit('0.') nomain;
/define NO_DECEDIT
/include qinclude,H_SPEC

/define COPYRIGHT_DSPEC
/include qinclude,COPYRIGHT

/include qinclude,CALLSTACK
/include qinclude,CMDRUNSRV
/include qinclude,TYPES_H
/include qinclude,XMLWRITER
/include qllist,llist_h

/include qinclude,JENKINS

dcl-c TAB_TEXT '  ';

dcl-ds g likeds(sharedChars_t) import;
dcl-ds g_xmlWriter likeds(xmlWriter_t) import;

//----------------------------------------------------------------------
// Writes the XML test cases section: one <testcase> element per test
// case, also with ONFAILURE(*CONTINUE), as the other outputs of
// RUCALLTST count the test cases.
//----------------------------------------------------------------------
dcl-proc Jenkins_writeTestCases export;
  dcl-pi *n;
    testSuite     likeds(testSuite_t) const;
    testSuiteName likeds(Object_t) const;
    result        likeds(testSuiteResult_t) const;
  end-pi;

  dcl-ds testCaseResult likeds(testCaseResult_t) based(pTestResult);

  g_xmlWriter.indLvl += 1;

  list_resetIteration(testSuite.testResults);
  pTestResult = list_getNext(testSuite.testResults);
  dow (pTestResult <> *null);
    Jenkins_writeTestCase(testCaseResult: testSuiteName);
    pTestResult = list_getNext(testSuite.testResults);
  enddo;

on-exit;
  g_xmlWriter.indLvl -= 1;

end-proc;

//----------------------------------------------------------------------
// Writes the <testcase> element of a test case. The outcome of the test
// case selects the child element: none for a success, <skipped>, one
// <failure> or one <error>. The log events of the test case go into
// <system-out>.
//----------------------------------------------------------------------
dcl-proc Jenkins_writeTestCase;
  dcl-pi *n extproc(*dclcase);
    testCaseResult likeds(testCaseResult_t) const;
    testSuiteName  likeds(Object_t) const;
  end-pi;

  dcl-s text like(xmlBufferLarge_t);
  dcl-s execTimeSecs like(execTimeSecs_t);

  dcl-c DIGITS %len(execTimeSecs);
  dcl-c DECPOS %decpos(execTimeSecs);

  execTimeSecs = %dech(testCaseResult.execTimeMSecs / 1000: DIGITS: DECPOS);

  text = indent() + '<testcase name="' + escapeXml(%trimr(testCaseResult.testName)) + '"';
  text += ' assertions="' + %char(testCaseResult.assertCnt) + '"';
  // TODO: should look which module exports this testcase
  text += ' classname="' + escapeXml(%trimr(testSuiteName.nm)) + '"';
  text += ' time="' + %char(execTimeSecs) + '"';
  text += ' timeUnit="' + TIME_UNIT_SECOND + '"';
  text += '>' + newLine();
  appendToXmlFile(text);

  select;
  when (testCaseResult.outcome = TEST_CASE_ERROR);
    writeError(testCaseResult);
  when (testCaseResult.outcome = TEST_CASE_FAILURE);
    writeFailure(testCaseResult);
  when (testCaseResult.outcome = TEST_CASE_SKIPPED);
    writeSkipped(testCaseResult);
  endsl;

  Jenkins_writeSystemOut(testCaseResult);

  // close <testcase> element
  text = indent() + '</testcase>' + newLine();
  appendToXmlFile(text);

end-proc;

//----------------------------------------------------------------------
// Writes the <skipped> element with the message of the skip event of a
// skipped test case.
//----------------------------------------------------------------------
dcl-proc writeSkipped;
  dcl-pi *n extproc(*dclcase);
    testCaseResult likeds(testCaseResult_t) const;
  end-pi;

  dcl-ds testEvent likeds(abstractTestEvent_t) based(pTestEvent);
  dcl-s text like(xmlBuffer_t);
  dcl-s i int(10);

  g_xmlWriter.indLvl += 1;

  for i = 1 to list_size(testCaseResult.hTestEvents);
    pTestEvent = list_get(testCaseResult.hTestEvents: i - 1);
    if (testEvent.outcome = TEST_CASE_SKIPPED);
      text = indent() + '<skipped message="'
             + escapeXml(%trimr(testEvent.skip.msg)) + '"/>' + newLine();
      appendToXmlFile(text);
      leave;
    endif;
  endfor;

on-exit;
  g_xmlWriter.indLvl -= 1;

end-proc;

//----------------------------------------------------------------------
// Writes one <failure> element with all confirmed failures of a test
// case, because Jenkins shows only the first <failure> of a <testcase>.
// The attribute 'message' is the message of the first failure. With more
// than one failure, every failure starts with its message.
//----------------------------------------------------------------------
dcl-proc writeFailure;
  dcl-pi *n extproc(*dclcase);
    testCaseResult likeds(testCaseResult_t) const;
  end-pi;

  dcl-ds testEvent likeds(abstractTestEvent_t) based(pTestEvent);
  dcl-s text like(xmlBufferLarge_t);
  dcl-s numFailures int(10);
  dcl-s numWritten int(10);
  dcl-s i int(10);

  g_xmlWriter.indLvl += 1;

  numFailures = 0;
  for i = 1 to list_size(testCaseResult.hTestEvents);
    pTestEvent = list_get(testCaseResult.hTestEvents: i - 1);
    if (isConfirmedFailure(testEvent));
      numFailures += 1;
    endif;
  endfor;

  numWritten = 0;
  for i = 1 to list_size(testCaseResult.hTestEvents);
    pTestEvent = list_get(testCaseResult.hTestEvents: i - 1);
    if (not isConfirmedFailure(testEvent));
      iter;
    endif;

    numWritten += 1;
    if (numWritten = 1);
      text = indent() + '<failure message="' + escapeXml(%trimr(testEvent.failure.msg)) + '">';
      appendToXmlFile(text);
    endif;

    if (numFailures > 1);
      text = '';
      if (numWritten > 1);
        text = CRLF;
      endif;
      text += CRLF + escapeXml(%trimr(testEvent.failure.msg));
      appendToXmlFile(text);
    endif;

    if (g_xmlWriter.xmlType = XML_JENKINS_TYPE_1);
      writeCallstackLines(testEvent.failure.pCallstk);
    else;
      Jenkins_writeTestCaseFailureV2(testEvent.failure);
    endif;
  endfor;

  if (numWritten > 0);
    if (g_xmlWriter.xmlType = XML_JENKINS_TYPE_1);
      text = newLine() + indent() + '</failure>' + newLine();
    else;
      text = '</failure>' + newLine();
    endif;
    appendToXmlFile(text);
  endif;

on-exit;
  g_xmlWriter.indLvl -= 1;

end-proc;

//----------------------------------------------------------------------
// Writes one <error> element with all errors of a test case and its
// confirmed failures, in the order of the events, because Jenkins shows
// only the first <error> of a <testcase>. The attributes are those of
// the first error. With more than one event, every event starts with its
// message.
//----------------------------------------------------------------------
dcl-proc writeError;
  dcl-pi *n extproc(*dclcase);
    testCaseResult likeds(testCaseResult_t) const;
  end-pi;

  dcl-ds testEvent likeds(abstractTestEvent_t) based(pTestEvent);
  dcl-s text like(xmlBufferLarge_t);
  dcl-s numEvents int(10);
  dcl-s isOpen ind;
  dcl-s i int(10);

  g_xmlWriter.indLvl += 1;

  numEvents = 0;
  for i = 1 to list_size(testCaseResult.hTestEvents);
    pTestEvent = list_get(testCaseResult.hTestEvents: i - 1);
    if (testEvent.outcome = TEST_CASE_ERROR or isConfirmedFailure(testEvent));
      numEvents += 1;
    endif;
  endfor;

  // start <error> element with the attributes of the first error
  isOpen = *off;
  for i = 1 to list_size(testCaseResult.hTestEvents);
    pTestEvent = list_get(testCaseResult.hTestEvents: i - 1);
    if (testEvent.outcome = TEST_CASE_ERROR);
      text = indent() + '<error message="'
             + escapeXml(%trimr(testEvent.error.msg.txt))
             + '" type="' + escapeXml(%trimr(testEvent.error.msg.id)) + '">'
             + newLine();
      appendToXmlFile(text);
      isOpen = *on;
      leave;
    endif;
  endfor;

  if (not isOpen);
    return;
  endif;

  for i = 1 to list_size(testCaseResult.hTestEvents);
    pTestEvent = list_get(testCaseResult.hTestEvents: i - 1);

    select;
    when (testEvent.outcome = TEST_CASE_ERROR);
      text = '';
      if (numEvents > 1);
        text = escapeXml(%trimr(testEvent.error.msg.txt)
                         + ' (' + %trimr(testEvent.error.msg.id) + ')') + newLine();
      endif;
      text += escapeXml(%trimr(testEvent.error.msg.qSndStmt.procNm) + ' ('
                        + %trim(testEvent.error.msg.qSndStmt.qPgm.nm) + '->'
                        + %trim(testEvent.error.msg.qSndStmt.qMod.nm) + ':');
      if (testEvent.error.msg.qSndStmt.specNb = *blank);
        text += '*N)' + newLine();
      else;
        text += escapeXml(%trim(testEvent.error.msg.qSndStmt.specNb) + ')') + newLine();
      endif;
      appendToXmlFile(text);

    when (isConfirmedFailure(testEvent));
      text = escapeXml(%trimr(testEvent.failure.msg));
      appendToXmlFile(text);
      if (g_xmlWriter.xmlType = XML_JENKINS_TYPE_1);
        writeCallstackLines(testEvent.failure.pCallstk);
      else;
        Jenkins_writeTestCaseFailureV2(testEvent.failure);
      endif;
      text = newLine();
      appendToXmlFile(text);
    endsl;
  endfor;

  // close <error> element
  text = indent() + '</error>' + newLine();
  appendToXmlFile(text);

on-exit;
  g_xmlWriter.indLvl -= 1;

end-proc;

//----------------------------------------------------------------------
// Returns *on, if a test case event is a failure, that was not monitored,
// e.g. with callp(e) assert().
//----------------------------------------------------------------------
dcl-proc isConfirmedFailure;
  dcl-pi *n ind extproc(*dclcase);
    testEvent likeds(abstractTestEvent_t) const;
  end-pi;

  return (testEvent.outcome = TEST_CASE_FAILURE and testEvent.failure.isConfirmed);

end-proc;

//----------------------------------------------------------------------
// Writes the entries of a callstack as lines of text, each starting
// with a new line, e.g.: iEqual (RUTESTCASE->ASSERT:124)
// NO PRETTY PRINTING!
//----------------------------------------------------------------------
dcl-proc writeCallstackLines;
  dcl-pi *n extproc(*dclcase);
    pCallstk pointer const;
  end-pi;

  dcl-s text like(xmlBufferLarge_t);
  dcl-ds callstkEnt likeds(callStkEnt_t) inz;

  Callstack_resetIteration(pCallstk);
  dow (Callstack_getNext(pCallstk: callstkEnt));
    text += CRLF + escapeXml(buildCallstackEntry(callstkEnt));
  enddo;

  appendToXmlFile(text);

end-proc;

//----------------------------------------------------------------------
// Writes the log events of a test case into a <system-out> element,
// one line per event: [INFO] message (line 6). Writes nothing, if no
// log event is written with the LOGLEVEL.
//----------------------------------------------------------------------
dcl-proc Jenkins_writeSystemOut;
  dcl-pi *n extproc(*dclcase);
    testCaseResult likeds(testCaseResult_t) const;
  end-pi;

  dcl-ds testEvent likeds(abstractTestEvent_t) based(pTestEvent);
  dcl-s text like(xmlBufferLarge_t);
  dcl-s numLines int(10);
  dcl-s i int(10);

  g_xmlWriter.indLvl += 1;

  numLines = 0;
  for i = 1 to list_size(testCaseResult.hTestEvents);
    pTestEvent = list_get(testCaseResult.hTestEvents: i - 1);
    if (testEvent.outcome = TEST_EVENT_LOG
        and isLogEventWritten(testEvent.log.level: g_xmlWriter.logLevel));
      if (numLines = 0);
        text = indent() + '<system-out>';
      else;
        text = CRLF;
      endif;
      text += escapeXml(fmtLogEventLine(testEvent.log));
      appendToXmlFile(text);
      numLines += 1;
    endif;
  endfor;

  if (numLines > 0);
    text = '</system-out>' + newLine();
    appendToXmlFile(text);
  endif;

on-exit;
  g_xmlWriter.indLvl -= 1;

end-proc;

//----------------------------------------------------------------------
// Builds a v1/v2 callstack entry.
//----------------------------------------------------------------------
dcl-proc buildCallstackEntry;
  dcl-pi *n like(xmlBuffer_t) extproc(*dclcase);
    callstkEnt likeds(callstkEnt_t) const;
  end-pi;

  dcl-s text like(xmlBuffer_t);

  text += callstkEnt.qStmt.procNm
            + ' (' + %trim(callstkEnt.qStmt.qPgm.nm) + '->'
                   + %trim(callstkEnt.qStmt.qMod.nm) + ':'
                   + %trim(callstkEnt.qStmt.specNb)
            + ')';

  return text;

end-proc;

// --------------------------------------------------------
// Appends a test case event in text format.
// --------------------------------------------------------
dcl-proc Jenkins_writeTestCaseFailureV2;
  dcl-pi *n extproc(*dclcase);
    testFailureEvent likeds(testFailureEvent_t) const;
  end-pi;

  dcl-s text like(xmlBuffer_t);

  text = g.START_CDATA;
  appendToXmlFile(text);

  Jenkins_writeCallStackAsTextV2(testFailureEvent.pCallstk);

  Jenkins_writeFailureValuesAsText(testFailureEvent);

  Jenkins_writeDiagnosticMessagesAsText(testFailureEvent);

  text = g.END_CDATA;
  appendToXmlFile(text);

end-proc;

//----------------------------------------------------------------------
// Appends the diagnostic messages in Json format.
// NO PRETTY PRINTING!
//----------------------------------------------------------------------
dcl-proc Jenkins_writeDiagnosticMessagesAsText;
  dcl-pi *n extproc(*dclcase);
    testFailureEvent likeds(testFailureEvent_t) const;
  end-pi;

  dcl-s text like(xmlBuffer_t);

  // add diagnostic messages
  if (testFailureEvent.logExpected.type = DT_UNDEFINED or
      testFailureEvent.logActual.type = DT_UNDEFINED);

    text = CRLF;
    appendToXmlFile(text);

    text = 'Diagnostic messages:' + CRLF;
    appendToXmlFile(text);

    if (testFailureEvent.logExpected.type = DT_UNDEFINED);
      text = TAB_TEXT
             + crtNoValueMsg(LABEL_EXPECTED: testFailureEvent.assertProc) + CRLF;
      appendToXmlFile(text);
    endif;

    if (testFailureEvent.logActual.type = DT_UNDEFINED);
      text = TAB_TEXT
             + crtNoValueMsg(LABEL_ACTUAL: testFailureEvent.assertProc) + CRLF;
      appendToXmlFile(text);
    endif;

  endif;

end-proc;

//----------------------------------------------------------------------
// Builds and returns a callstack version 2 item.
// NO PRETTY PRINTING!
//----------------------------------------------------------------------
dcl-proc Jenkins_writeCallStackAsTextV2;
  dcl-pi *n extproc(*dclcase);
    pCallstk pointer const;
  end-pi;

  dcl-s size int(10);
  dcl-s text like(xmlBuffer_t);
  dcl-ds callstkEnt likeds(callstkEnt_t) inz;

  size = Callstack_getNumE(pCallstk);

  if (size = 0);
    return;
  endif;

  text = CRLF;
  appendToXmlFile(text);

  text = 'Callstack:' + CRLF;
  appendToXmlFile(text);

  Callstack_resetIteration(pCallstk);
  dow (Callstack_getNext(pCallstk: callstkEnt));
    // example: iEqual (RUTESTCASE->ASSERT:124)
    text = TAB_TEXT + escapeCData(buildCallstackEntry(callstkEnt)) + CRLF;
    appendToXmlFile(text);
  enddo;

end-proc;

//----------------------------------------------------------------------
// Appends the log value (expected and actual) to the Json object.
//----------------------------------------------------------------------
dcl-proc Jenkins_writeFailureValuesAsText;
  dcl-pi *n extproc(*dclcase);
    testFailureEvent likeds(testFailureEvent_t) const;
  end-pi;

  Jenkins_writeLogValueAsText(LABEL_EXPECTED: testFailureEvent.logExpected);
  Jenkins_writeLogValueAsText(LABEL_ACTUAL: testFailureEvent.logActual);

end-proc;

//----------------------------------------------------------------------
// Appends a log value (expected or actual) to the Json object.
// NO PRETTY PRINTING!
//----------------------------------------------------------------------
dcl-proc Jenkins_writeLogValueAsText;
  dcl-pi *n extproc(*dclcase);
    name     varchar(20) const;
    logValue likeds(logValue_t) const;
  end-pi;

  dcl-s text like(xmlBuffer_t);
  dcl-s formattedName like(Name);

  if (logValue.type = DT_UNDEFINED);
    return;
  endif;

  formattedName = name;
  %subst(formattedName: 1: 1) = %upper(formattedName: 1: 1);

  text = CRLF;
  appendToXmlFile(text);

  text = formattedName + ':' + CRLF;
  appendToXmlFile(text);

  text = '  ' + escapeCData(logValue.value) + CRLF;
  appendToXmlFile(text);

end-proc;

