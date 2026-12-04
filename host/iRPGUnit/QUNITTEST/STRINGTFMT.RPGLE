**FREE
// ==========================================================================
//  iRPGUnit - STRINGT Unit Test Helper.
// ==========================================================================
//  Copyright (c) 2026 iRPGUnit Project Team
//  All rights reserved. This program and the accompanying materials
//  are made available under the terms of the Common Public License v1.0
//  which accompanies this distribution, and is available at
//  http://www.eclipse.org/legal/cpl-v10.html
// ==========================================================================
// >>PRE-COMPILER<<
//   >>CRTCMD<<  CRTRPGMOD MODULE(&LI/&OB) SRCFILE(&SL/&SF) SRCMBR(&SM);
//   >>IMPORTANT<<
//     >>PARM<<  OPTION(*SRCSTMT *EVENTF);
//     >>PARM<<  DBGVIEW(*LIST);
//   >>END-IMPORTANT<<
//   >>EXECUTE<<
//   >>CMD<<     CRTPGM PGM(&LI/&OB) MODULE(&LI/&OB) +
//                 BNDDIR(&LI/IRPGUNIT) ACTGRP(*NEW);
// >>END-PRE-COMPILER<<
// ==========================================================================
//  Formats a numeric value with formatNumeric() of module STRING.
//  Module STRING is compiled with DECEDIT(*JOBRUN) and fixes the decimal
//  format of the job at its first call in an activation. Created with
//  ACTGRP(*NEW), this program uses the current decimal format of the job
//  at every call. Called by test case testFormatNumeric() of STRINGT.
// ==========================================================================

ctl-opt Main(main) Option(*SrcStmt);

//----------------------------------------------------------------------
//   Imported Procedures
//----------------------------------------------------------------------

/include qinclude,TYPES_H
/include qinclude,STRING

//----------------------------------------------------------------------
//   Main Procedure
//----------------------------------------------------------------------

dcl-proc main;
  dcl-pi *n extpgm('STRINGTFMT');
    i_value    like(assertNumeric_t) const;
    o_result   varchar(128);
  end-pi;

  o_result = formatNumeric(i_value);

end-proc;
