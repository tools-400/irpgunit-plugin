**FREE
// ==========================================================================
//  iRPGUnit Fixture - skip() in setUp is an error.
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
//   skip() is not allowed here: error.
//----------------------------------------------------------------------
dcl-proc setUp export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  skip('Not allowed in setUp');

end-proc;

//----------------------------------------------------------------------
//   Error, because of skip() in setUp.
//----------------------------------------------------------------------
dcl-proc test_one export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  assert(*on: 'Not reached');

end-proc;

//----------------------------------------------------------------------
//   Error, because of skip() in setUp.
//----------------------------------------------------------------------
dcl-proc test_two export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  assert(*on: 'Not reached');

end-proc;
