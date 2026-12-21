**FREE
// ==========================================================================
//  iRPGUnit Fixture - skip() in setUpSuite skips all test cases.
// ==========================================================================
//  Copyright (c) 2026 iRPGUnit Project Team
//  All rights reserved. This program and the accompanying materials
//  are made available under the terms of the Common Public License v1.0
//  which accompanies this distribution, and is available at
//  http://www.eclipse.org/legal/cpl-v10.html
// ==========================================================================
//    >>PRE-COMPILER<<
//      >>CRTCMD<<  RUCRTRPG    TSTPGM(&LI/&OB) +
//                              SRCFILE(&SL/&SF) SRCMBR(&SM);
//      >>IMPORTANT<<
//        >>PARM<< COPTION(*SRCSTMT *EVENTF);
//        >>PARM<< DBGVIEW(*LIST);
//      >>END-IMPORTANT<<
//      >>EXECUTE<<
//    >>END-PRE-COMPILER<<
// ==========================================================================

ctl-opt NoMain Option(*SrcStmt);

//----------------------------------------------------------------------
//   Imported Procedures
//----------------------------------------------------------------------

/include qinclude,TESTCASE

//----------------------------------------------------------------------
//   Skips all test cases of the suite.
//----------------------------------------------------------------------
dcl-proc setUpSuite export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  logInfo('Log message of setUpSuite');
  skip('Test suite skipped in setUpSuite');

end-proc;

//----------------------------------------------------------------------
//   Runs also after skip() in setUpSuite.
//----------------------------------------------------------------------
dcl-proc tearDownSuite export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  logInfo('Log message of tearDownSuite');

end-proc;

//----------------------------------------------------------------------
//   Skipped by setUpSuite.
//----------------------------------------------------------------------
dcl-proc test_one export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  assert(*on: 'Not reached');

end-proc;

//----------------------------------------------------------------------
//   Skipped by setUpSuite.
//----------------------------------------------------------------------
dcl-proc test_two export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  assert(*on: 'Not reached');

end-proc;
