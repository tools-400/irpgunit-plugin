**free
// ==========================================================================
//  iRPGUnit - Implementation of RUCRT* commands.
// ==========================================================================
//  Copyright (c) 2013-2019 iRPGUnit Project Team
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

ctl-opt nomain;
/include qinclude,H_SPEC
/include qinclude,COPYRIGHT


//----------------------------------------------------------------------
//   IMPORTS
//----------------------------------------------------------------------

/include qinclude,JOBLOG
/include qinclude,STRING
/include qinclude,LSTSPLF
/include qinclude,PGMMSG
/include qinclude,TYPES_H
/include qinclude,SRCMBR
/include qinclude,STMF
/include qinclude,SYSTEMAPI
/include qinclude,TESTUTILS
/include qinclude,TAGTST
/include qinclude,OBJECT
/include qinclude,OSVERSION
/include qinclude,PGMMSG
/include qinclude,ERRORCODE
/include qinclude,MEMMGR

/include qsysinc,QCAPCMD
/include qsysinc,QCDRCMDD
/include qsysinc,STAT


//----------------------------------------------------------------------
//   PUBLIC PROTOTYPES
//----------------------------------------------------------------------

/include qinclude,CRTTST

//----------------------------------------------------------------------
//   TYPE TEMPLATE
//----------------------------------------------------------------------

dcl-ds jobLogUserData_t qualified template;
  timelimit timestamp;
  crtmsgid  char(7);
  modules   likeds(objectArray_t) inz;
end-ds;

// Names of the compile listings deleted by DLTSPLF(*YES):
// test program + modules (objectArray_t)
dcl-ds dltSplfUserData_t qualified template;
  numNames  int(10);
  name      char(10) dim(52);
end-ds;

// Debug views of SQL sources: DBGVIEW of the SQL precompiler and DBGVIEW,
// that is added to COMPILEOPT for the compiler (see getSqlDbgViews()).
dcl-ds sqlDbgViews_t qualified template;
  precompiler like(dbgView_t);
  compiler    like(dbgView_t);
end-ds;


//----------------------------------------------------------------------
//   GLOBAL VARIABLES
//----------------------------------------------------------------------

dcl-ds srvPgm likeds(object_t);


//---------------------------------------------------------------------
//   MAIN PROGRAM
//---------------------------------------------------------------------

dcl-proc crtTst export;
  dcl-pi *n;
    testPgm        likeds(object_t) const;
    srcFile        likeds(object_t) const;
    srcMbr         like(srcMbr_t.mbr) const;
    srcStmf        like(ifsStmf_t) const;
    text           like(text_t) const;
    cOption        likeds(options_t) const;
    dbgView        like(dbgView_t) const;
    bndSrvPgm      likeds(objectArray_t) const;
    bndDir         likeds(objectArray_t) const;
    bOption        likeds(options_t) const;
    define         likeds(defines_t) const;
    dltSplF        like(yesno_t) const;
    dltMod         like(yesNo_t) const;
    actGrp         like(activationGroup_t) const;
    bModules       likeds(objectArray_t) const;
    pRpgPpOpt      like(rpgPpOpt_t) const;
    pOption        likeds(options_t) const;
    compileOpt     like(compileOpt_t) const;
    compilerParams like(compilerParams_t) const;
    linkerParams   like(linkerParams_t) const;
    targetRls      like(targetRelease_t) const;
    incDir         likeds(incDir_t) const;
    tgtCcsid       like(tgtCcsid_t) const;
  end-pi;

  dcl-ds modules likeds(bModules) inz;
  dcl-s srcType varchar(10);
  dcl-s textRslv like(text) inz;
  dcl-s i int(10);
  dcl-s isEventF ind inz(*off);
  dcl-ds qSrcFile likeds(object_t) inz;
  dcl-s libRslv char(10);
  dcl-s startcompiletime timestamp;
  dcl-ds modulescreated likeds(objectArray_t) inz;
  dcl-s srcMbrRslv like(srcMbr);
  dcl-s localSrcStmf like(srcStmf);
  dcl-ds st_stat likeds(st_stat_t) inz;
  dcl-s srcCcsid like(ccsid_t);
  dcl-s rc int(10);

  dcl-s isError ind;

  qSrcFile = srcFile;

  if (srcMbr = '*TSTPGM');
    srcMbrRslv = testPgm.nm;
  else;
    srcMbrRslv = srcMbr;
  endif;

  if (isStmf(srcStmf));

    // Verify that the source stream file exists
    localSrcStmf = %trim(%xlate(%char(BACK_SLASH): '/': srcStmf));
    rc = stat(localSrcStmf: st_stat); // -1 = error, not found
    if (rc = -1);
      sndEscapeMsgAboveCtlBdy('Stream file not found: ' + localSrcStmf);
    endif;

    srcCcsid = Stmf_getCcsid(localSrcStmf);

    // Validate we have a source member type
    srcType = uCase(Stmf_getType(localSrcStmf));
    if (srcType = '');
      sndEscapeMsgAboveCtlBdy( 'Could not retrieve source type of stream file '
                             + localSrcStmf
                             + '.' );
    endif;

    // INCDIR of CRTSQLRPGI and CRTSQLCBLI accepts only one directory.
    // With INCDIR in COMPILEOPT the compiler does not get the directories
    // of INCDIR, so that the directories 2-n would get lost.
    if ((srcType = MBR_SQLRPGLE or srcType = MBR_SQLCBLLE)
        and incDir.size > 1
        and containsParm(compileOpt: PARM_INCDIR));
      sndEscapeMsgAboveCtlBdy(
         'Only one directory is allowed for INCDIR, if COMPILEOPT +
          contains INCDIR. INCDIR is passed to the SQL precompiler, +
          which accepts only one directory, and the directories of +
          COMPILEOPT to the compiler.');
    endif;
  else;

    // Verify that the source file exists
    if (not Object_exists(qSrcFile: '*FILE'));
      if (not startsWith('*': qSrcFile.lib) and not Object_exists(qSrcFile.lib: '*LIB'));
        sndEscapeMsgAboveCtlBdy('Library ''' + %trim(qSrcFile.lib) + ''' not found.');
      else;
        sndEscapeMsgAboveCtlBdy(
           'Source file ''' + %trim(qSrcFile.nm) + ''' not found in library '''
           + %trim(qSrcFile.lib) + '.''');
      endif;
    endif;

    libRslv = Object_resolveLibrary(qSrcFile: '*FILE');
    if (libRslv = '');
      sndEscapeMsgAboveCtlBdy('Library ' + %trim(qSrcFile.lib) + ' not found.' );
    endif;

    qSrcFile.lib = libRslv;

    // Verify that the source member exists
    if (not Object_exists(qSrcFile: '*FILE': srcMbrRslv));
      sndEscapeMsgAboveCtlBdy(
         'Member ' + %trim(srcMbrRslv) + ' not found in source file ' +
                     %trim(qSrcFile.lib) + '/' + %trim(qSrcFile.nm) + '.' );
    endif;

    srcCcsid = SrcMbr_getCcsid(qSrcFile);

    // Ensure we have a valid EVFEVENT file member name for RDi.
    // Check the parameter, not the resolved member name. Check both
    // lists of options, because both are passed to the compiler.
    if (srcMbr = '*TSTPGM');
      for i = 1 to coption.size;
        if (coption.option(i) = '*EVENTF');
          isEventF = *on;
        endif;
      endfor;
      for i = 1 to poption.size;
        if (poption.option(i) = '*EVENTF');
          isEventF = *on;
        endif;
      endfor;
      if (isEventF);
        sndEscapeMsgAboveCtlBdy(
           'Compile option *EVENTF is not +
            allowed with source member *TSTPGM, +
            because it does not work in RDi. Specify +
            the name of the source member.' );
      endif;
    endif;

    // Validate we have a source member type
    srcType = uCase(SrcMbr_getType(srcFile: srcMbrRslv));
    if (srcType = '');
      sndEscapeMsgAboveCtlBdy( 'Could not retrieve source type of member '
                             + %trim(srcMbrRslv)
                             + ' of file '
                             + %trim(srcFile.lib) + '/' + %trim(srcFile.nm)
                             + '.' );
    endif;
  endif;

  modules = resolveLibraries(bModules);

  isError = *off;

  monitor;

    select;
    when text = '*SRCMBRTXT';
      if (isStmf(localSrcStmf));
        textRslv = '';
      else;
        textRslv = SrcMbr_getDescription(qSrcFile: srcMbrRslv);
      endif;
    when text = '*BLANK';
      textRslv = '';
    when text = '*DEFAULT';
      textRslv = 'RPGUnit - Test Case';
    when not startsWith('RPGUnit' : text);
      textRslv = 'RPGUnit - ' + text;
    other;
      textRslv = text;
    endsl;

    startcompiletime = %timestamp();

    select;
    when (srcType = MBR_RPGLE or srcType = MBR_SQLRPGLE);
      addModule( modules : testPgm : *on); // Add to position #1.
      // QDEVTOOLS/QLNCMSG RNS9305 - Module &1 placed in library &2.
      crtRpgMod(testPgm: qSrcFile: srcMbrRslv: localSrcStmf: coption: dbgview:
                 pRpgPpOpt: poption: compileopt: compilerParams:
                 targetRls: define: incDir: tgtCcsid: srcCcsid);
      modulescreated = getCreatedModulesFromJobLog(
                         MOD_CRT_RPG : startcompiletime );
      addModules( modules : modulescreated );
    when (srcType = MBR_CBLLE or srcType = MBR_SQLCBLLE);
      // There is no test case module to add for Cobol ==> See: *PGMID
      // QDEVTOOLS/QLNCMSG LNC0899 - Module &1 placed in library &2.
      crtCblMod(testPgm: qSrcFile: srcMbrRslv: localSrcStmf: coption: dbgview:
                 poption: compileopt: compilerParams:
                 targetRls: define: incDir: tgtCcsid: srcCcsid);
      modulescreated = getCreatedModulesFromJobLog(
                         MOD_CRT_CBL : startcompiletime );
      addModules( modules : modulescreated );
    other;
      sndEscapeMsgAboveCtlBdy(
        'Source type ' + addQuotes(srcType) + ' is not supported.' );
    endsl;

    srvPgm = crtSrvPgm(
                testPgm : bndSrvPgm : bndDir : modules : bOption :
                actGrp : textRslv : linkerParams : targetRls);

    tagTstSrvPgm(srvPgm : qSrcFile : srcMbrRslv: localSrcStmf);
    // sndCompMsg( 'Updated (tagged) test suite ' + %trim(srvPgm.nm) + '.' );

    sndCompMsg( 'Test program ' + %trim(srvPgm.nm)
              + ' created in library ' + %trim(srvPgm.lib) + '.' );

  on-error;
    isError = *on;
  endmon;

  // Compile listings are deleted on success only.
  monitor;
    deleteModulesAndSpooledFiles(
      dltsplf = *on and not isError : dltMod : startcompiletime :
      testPgm : modulescreated );
  on-error;
  endmon;

  if (isError);
    if (srvPgm.nm <> '' and srvPgm.lib <> '');
      sndEscapeMsgAboveCtlBdy( 'Unable to update (tag) test suite '
                               + %trim(srvPgm.nm) + '.' );
    else;
      sndEscapeMsgAboveCtlBdy( 'Unable to create test '
                               + %trim(testPgm.nm) + '.' );
    endif;
  endif;

  *inlr = *on;

end-proc;


dcl-proc isStmf;
  dcl-pi *n ind extproc(*dclcase);
    stmf like(ifsStmf_t) const;
  end-pi;

  if (stmf <> '');
    return *on;
  else;
    return *off;
  endif;

end-proc;

///
// Returns *on, if a list of objects is the single value *NONE. The
// command passes a single value as the first and only item of the list,
// without a library.
///
dcl-proc isNone;
  dcl-pi *n ind extproc(*dclcase);
    objects likeds(objectArray_t) const;
  end-pi;

  return (objects.size = 1 and objects.object(1).nm = '*NONE');

end-proc;


dcl-proc resolveLibraries;
  dcl-pi *n likeds(objectArray_t) extproc(*dclcase);
    modules likeds(objectArray_t) const;
  end-pi;

  dcl-s i int(10);
  dcl-ds rtnModules likeds(modules) inz;
  dcl-s libResolved char(10);

  clear rtnModules;

  if (isNone(modules));
    return rtnModules;
  endif;

  for i = 1 to modules.size;

    if (startsWith( '*' : modules.object(i).lib));
      libResolved = Object_resolveLibrary(modules.object(i): '*MODULE');
    else;
      libResolved = modules.object(i).lib;
    endif;

    if (libResolved = '');
      sndEscapeMsgAboveCtlBdy( 'Could not resolve module '
      +  Object_qName(modules.object(i)) );
    endif;

    rtnModules.size += 1;
    rtnModules.object(rtnModules.size).nm = modules.object(i).nm;
    rtnModules.object(rtnModules.size).lib = libResolved;
  endfor;

  return rtnModules;

end-proc;


dcl-proc getCreatedModulesFromJobLog;
  dcl-pi *n likeds(objectArray_t) extproc(*dclcase);
    crtmsgid  char(7) const;
    timelimit timestamp const;
  end-pi;

  dcl-ds hreader likeds(hJobLogReader_t);
  dcl-ds userdata likeds(jobLogUserData_t);

  clear userdata;
  userdata.timelimit = timelimit;
  userdata.crtmsgid = crtmsgid;

  hreader = JobLogReader_init(JL_RD_PREVIOUS);
  joblogreader_addfield(hreader: OLJL_RPL_DATA);
  joblogreader_read(hreader: %paddr('jobLogCallback'): %addr(userdata));

  return userdata.modules;

end-proc;


dcl-proc jobLogCallback;
  dcl-pi *n ind extproc(*dclcase);
    i_hMsgInfo    pointer const;
    i_pUserData   pointer const;
    i_msgId       char(7) const;
    i_msgText     varchar(132) const;
    i_msgSentTime timestamp const;
  end-pi;

  dcl-ds userData likeds(jobLogUserData_t) based(i_pUserData);

  dcl-s msgData char(100);
  dcl-ds module likeds(object_t);

  dcl-ds rns9305 qualified based(pMsgData);
    mod char(10);
    lib char(10);
  end-ds;

  dcl-ds lnc0899 qualified based(pMsgData);
    length int(5);
    data   char(10);
  end-ds;

  if (i_msgSentTime < userData.timelimit);
    return *off;
  endif;

  if (i_msgId = userData.crtmsgid);

    msgData = JobLogReader_getCharValue(i_hMsgInfo: OLJL_RPL_DATA);
    pMsgData = %addr(msgData);

    select;
    when (userData.crtmsgid = MOD_CRT_RPG);
      module.nm = rns9305.mod;
      module.lib = rns9305.lib;
      addModule( userData.modules : module );
    when (userData.crtmsgid = MOD_CRT_CBL);
      module.nm = %subst(lnc0899.data: 1: lnc0899.length);
      pMsgData += lnc0899.length + %size(lnc0899.length); // push pointer to next *VARY field
      module.lib = %subst(lnc0899.data: 1: lnc0899.length);
      addModule( userData.modules : module );
    endsl;
  endif;

  return *on;

end-proc;


dcl-proc addModules;
  dcl-pi *n extproc(*dclcase);
    modules likeds(objectArray_t);
    items   likeds(objectArray_t);
  end-pi;

  dcl-s i int(10);


  for i = 1 to items.size;
    addModule(modules: items.object(i));
  endfor;

end-proc;


dcl-proc addModule;
  dcl-pi *n extproc(*dclcase);
    modules    likeds(objectArray_t);
    module     likeds(object_t) const;
    isfirstmod ind options(*nopass) const;
  end-pi;

  dcl-s i int(10);
  dcl-s r int(10);


  if (%parms() >= %parmnum(isfirstmod));
    // First remove module (if found)
    for i = 1 to modules.size;
      if (module.nm = modules.object(i).nm and
        module.lib = modules.object(i).lib);
        r = i;
      endif;
      if (r > 0 and  r < i);
        modules.object(r) = modules.object(i);
        clear modules.object(i);
        r = i;
      endif;
    endfor;
    if (r > 0 and r < i);
      modules.size -= (i - r);
    endif;
    // Shift modules 1 item up
    for i = modules.size downto 1;
      modules.object(i + 1) = modules.object(i);
      clear modules.object(i);
    endfor;
    modules.size += 1;
    modules.object(1) = module;
  else;
    for i = 1 to modules.size;
      if (module.nm = modules.object(i).nm and
        module.lib = modules.object(i).lib);
        return;
      endif;
    endfor;
    modules.size += 1;
    modules.object(modules.size) = module;
  endif;

end-proc;


dcl-proc crtRpgMod;
  dcl-pi *n extproc(*dclcase);
    testpgm        likeds(object_t) const;
    srcFile        likeds(object_t) const;
    srcMbr         like(srcMbr_t.mbr) const;
    srcStmf        like(ifsStmf_t) const;
    coption        likeds(options_t) const;
    dbgview        like(dbgView_t) const;
    prpgppopt      like(rpgPpOpt_t) const;
    poption        likeds(options_t) const;
    compileOpt     like(compileOpt_t) const;
    compilerParams like(compilerParams_t) const;
    targetRls      like(targetRelease_t) const;
    define         likeds(defines_t) const;
    incDir         likeds(incDir_t) const;
    tgtCcsid       like(tgtCcsid_t) const;
    srcCcsid       like(cvtCcsid_t) const;
  end-pi;

  // A command to be executed.
  dcl-s cmd like(cmd_t);

  cmd = getCrtRpgModCmd(testpgm: srcFile: srcMbr: srcStmf: coption: dbgview:
                        prpgppopt: poption: compileOpt: compilerParams: targetRls:
                        define: incDir: tgtCcsid: srcCcsid);
                        sndCmdToJobLog(cmd);
                        qcmdexc(cmd: %len(cmd));

end-proc;


dcl-proc sndCmdToJobLog;
  dcl-pi *n extproc(*dclcase);
    cmd like(cmd_t) options(*varsize) const;
  end-pi;

  dcl-s start int(10);
  dcl-s end int(10);
  dcl-s chunk varchar(74);

  dcl-c INDENT_2 '  ';

  // Send CL command
  start = 1;
  end = %scan(' ': cmd);
  if (end = 0);
    sndInfoMsg(cmd);
    return;
  endif;

  chunk = %subst(cmd: start: end - 1);
  sndInfoMsg(chunk);
  start = end + 1;

  // Send command parameters
  sndCmdParmToJobLog(%subst(cmd: start): INDENT_2);

end-proc;


dcl-proc sndCmdParmToJobLog;
  dcl-pi *n extproc(*dclcase);
    cmdParams   like(cmd_t) options(*varsize) const;
    firstIndent varchar(4) const;
  end-pi;

  dcl-s start int(10);
  dcl-s end int(10);
  dcl-s length int(10);
  dcl-s offset int(10);
  dcl-s chunk varchar(74);
  dcl-s count int(10);
  dcl-s indention varchar(4);

  dcl-c INDENT_2 '  ';

  start = 1;
  count = 0;

  dou (start > %len(cmdParams) or end = 0);

    // Skip keyword
    end = %scan('(': cmdParams: start);
    if (end > 0);
      // Find end of keywork parameters
      dow (end <= %len(cmdParams));
        if (%subst(cmdParams: end: 1) = '(');
          count += 1;
        elseif (%subst(cmdParams: end: 1) = ')');
          count -= 1;
          if (count = 0);
            // Send KEYWORD(...) to job log
            indention = firstIndent;
            length = end - start + 1;
            offset = 0;
            dow (length > 0);
              if (length + %len(indention) <= %len(chunk: *max));
                chunk = %subst(cmdParams: offset + start: length);
              else;
                chunk = %subst(cmdParams: offset + start: %len(chunk: *max) - %len(indention));
              endif;
              sndInfoMsg(indention + %trim(chunk));
              indention = firstIndent + INDENT_2;
              length -= %len(chunk);
              offset += %len(chunk);
            enddo;
            start = end + 1;
          endif;
        endif;
        end += 1;
      enddo;
    endif;

  enddo;

end-proc;


dcl-proc crtCblMod;
  dcl-pi *n;
    testpgm        likeds(object_t) const;
    srcFile        likeds(object_t) const;
    srcMbr         like(srcMbr_t.mbr) const;
    srcStmf        like(ifsStmf_t) const;
    coption        likeds(options_t) const;
    dbgview        like(dbgView_t) const;
    poption        likeds(options_t) const;
    compileOpt     like(compileOpt_t) const;
    compilerParams like(compilerParams_t) const;
    targetRls      like(targetRelease_t) const;
    define         likeds(defines_t) const;
    incDir         likeds(incDir_t) const;
    tgtCcsid       like(tgtCcsid_t) const;
    srcCcsid       like(cvtCcsid_t) const;
  end-pi;

  // A command to be executed.
  dcl-s cmd like(cmd_t);


  cmd = getCrtCblModCmd(testpgm: srcFile: srcMbr: srcStmf: coption: dbgview:
                        poption: compileOpt: compilerParams: targetRls:
                        define: incDir: tgtCcsid: srcCcsid);
  sndInfoMsg(cmd);
  qcmdexc(cmd: %len(cmd));

end-proc;


dcl-proc deleteModulesAndSpooledFiles export;
  dcl-pi *n;
    dltSplf   ind const;
    dltMod    ind const;
    startTime timestamp const;
    testPgm   likeds(object_t) const;
    modules   likeds(objectArray_t) const;
  end-pi;


  dcl-s i int(10);
  dcl-s cmd like(cmd_t);

  dcl-ds hLister likeds(hSplfLister_t);
  dcl-ds qJob likeds(job_t);
  dcl-ds userData likeds(dltSplfUserData_t) inz;

  for i = 1 to modules.size;
    if (dltMod);
      cmd = getDltModCmd( modules.object(i) );
      monitor;
        qcmdexc(cmd: %len(cmd));
      on-error;
        // Delete the other modules and the compile listings anyway.
      endmon;
    endif;
  endfor;

  if (dltSplf);
    // The compile listings are the spooled files of this job, that
    // have been created since the compilation started and that are
    // named like the test program or one of the created modules.
    userData.numNames = 1;
    userData.name(userData.numNames) = testPgm.nm;
    for i = 1 to modules.size;
      userData.numNames += 1;
      userData.name(userData.numNames) = modules.object(i).nm;
    endfor;

    clear qJob;
    qJob.name = '*';

    hLister = splflister_init(qJob);
    SplFLister_setStartTime(hLister: startTime);
    splfLister_list(hLister: %paddr('deleteSplfCallback'): %addr(userData));
  endif;

end-proc;


dcl-proc deleteSplfCallback;
  dcl-pi *n ind extproc(*dclcase);
    i_hsplf      pointer const;
    i_puserdata  pointer const;
    i_splfnm     char(10) const;
    i_qJob       likeds(job_t) const;
    i_splfnbr    int(10) const;
    i_filestatus char(10) const;
  end-pi;

  dcl-ds userData likeds(dltSplfUserData_t) based(i_puserdata);
  dcl-s cmd like(cmd_t);

  // Keep spooled files, that are not a compile listing.
  if (%lookup(i_splfnm: userData.name: 1: userData.numNames) = 0);
    return *on;
  endif;

  cmd = 'DLTSPLF FILE(' + %trim(i_splfnm) + ') +
  JOB(' + %trim(i_qJob.nbr) + '/' +
  %trim(i_qJob.user) + '/' +
  %trim(i_qJob.name) + ') +
  SPLNBR(' + %char(i_splfnbr) + ')';

  qcmdexc(cmd: %len(cmd));

return *on;

end-proc;

dcl-proc crtSrvPgm;
  dcl-pi *n likeds(object_t) extproc(*dclcase);
    testPgm      likeds(object_t) const;
    bndSrvPgm    likeds(objectArray_t) const;
    bndDir       likeds(objectArray_t) const;
    module       likeds(objectArray_t) const;
    bOption      likeds(options_t) const;
    actGrp       like(activationGroup_t) const;
    text         like(text_t) const;
    linkerParams like(linkerParams_t) const;
    targetRls    like(targetRelease_t) const;
  end-pi;

  // Export all procedures from the service program.
  dcl-c export_all '*ALL';
  // A command to be executed.
  dcl-s cmd like(cmd_t);
  // Bound Service Programs, with RPGUnit services included.
  dcl-ds bndSrvPgmWithRU likeds(objectArray_t);
  // Completion message data.
  dcl-s compMsgData char(256);
  // Target service program.
  dcl-ds targetSrvPgm likeds(object_t);

  dcl-s i int(10);
  dcl-s haveRpgUnitRuntime ind;

  clear bndSrvPgmWithRU;
  haveRpgUnitRuntime = *off;
  // *NONE is a single value and cannot be passed together with RUTESTCASE.
  if (not isNone(bndSrvPgm));
    for i = 1 to bndSrvPgm.size;
      bndSrvPgmWithRU.object = bndSrvPgm.object;
      bndSrvPgmWithRU.size += 1;
      if (bndSrvPgmWithRU.object(i).nm = 'RUTESTCASE');
        haveRpgUnitRuntime = *on;
      endif;
    endfor;
  endif;

  if (not haveRpgUnitRuntime);
    bndSrvPgmWithRU.size += 1;
    bndSrvPgmWithRU.object(bndSrvPgmWithRU.size).nm = 'RUTESTCASE';
    bndSrvPgmWithRU.object(bndSrvPgmWithRU.size).lib = '*LIBL';
  endif;

  cmd = getCrtSrvPgmCmd(testPgm: bndSrvPgmWithRU: bndDir: module
                        :bOption : export_all: actGrp: text: linkerParams: targetRls);
 sndInfoMsg( cmd );
  qcmdexc( cmd : %len(cmd) );

  compMsgData = rcvMsgData( '*COMP' );
  targetSrvPgm = %subst( compMsgData : 1 : 20 );

  return targetSrvPgm;

end-proc;


dcl-proc getCrtSrvPgmCmd export;
  dcl-pi *n like(cmd_t);
    testpgm   likeds(object_t) const;
    bndsrvpgm likeds(objectArray_t) const;
    bnddir    likeds(objectArray_t) const;
    modules   likeds(objectArray_t) const;
    options   likeds(options_t) const;
    export    like(export_t) const;
    actgrp    like(activationGroup_t) const;
    text      like(text_t) const;
    lnkParm   like(linkerParams_t) const;
    targetrls like(targetRelease_t) const;
  end-pi;

  // Command string accumulator.
  dcl-s cmd like(cmd_t);


  cmd = 'CRTSRVPGM SRVPGM(' + serializeObjectName( testpgm ) + ') ';
  cmd += serializeObjectArray( 'MODULE'    : modules   );
  cmd += serializeObjectArray( 'BNDSRVPGM' : bndsrvpgm );
  cmd += serializeObjectArray( 'BNDDIR'    : bnddir    );
  cmd += serializeOptions( 'OPTION' : options );
  cmd += serializeValue( 'ACTGRP' : actgrp );
  cmd += serializeString( 'TEXT' : text );
  cmd += serializeValue( 'TGTRLS' : targetrls );
  cmd += serializeString( 'DETAIL' : '*BASIC' );


  // append arbitrary compile parameters
  cmd += serializeArbitraryParams(lnkParm);

  if export <> *blank;
    cmd += 'EXPORT(' + %trim(export) + ') ';
  endif;

  cmd = formatCommand(cmd);

  return cmd;

end-proc;


dcl-proc formatCommand;
  dcl-pi *n like(cmd_t) extproc(*dclcase);
    cmd like(cmd_t) const;
  end-pi;

  dcl-ds optCtrlBlk likeds(qcapcmd_optCtrlBlk_t);

  dcl-s rtncmd char(32702);
  dcl-s rtncmdlenavl int(10);
  dcl-ds errcode likeds(percolateErrors_t) inz(*likeds);

  clear optCtrlBlk;
  optCtrlBlk.typeCmdPrc = 1;     // QCMDCHK API
  optCtrlBlk.dbcs_data = '0';    // ignore DBCS
  optCtrlBlk.prmtAction = '0';   // never prompt
  optCtrlBlk.cmdStrSyntax = '0'; // AS/400 Syntax
  optCtrlBlk.msgRtvKey = '';     // no msg key
  optCtrlBlk.res_01 = *allx'00';

  qcapcmd(cmd : %len(cmd) : optCtrlBlk : %size(optCtrlBlk) : 'CPOP0100'
          : rtncmd : %len(rtncmd) : rtncmdlenavl : errcode);

  return %subst(rtncmd: 1: rtncmdlenavl);

end-proc;


dcl-proc getCrtRpgModCmd export;
  dcl-pi *n like(cmd_t);
    testPgm        likeds(object_t) const;
    srcFile        likeds(object_t) const;
    srcMbr         like(srcMbr_t.mbr) const;
    srcStmf        like(ifsStmf_t) const;
    cOption        likeds(options_t) const;
    dbgView        like(dbgView_t) const;
    pRpgPpOpt      like(rpgPpOpt_t) const;
    pOptions       likeds(options_t) const;
    compileOpt     like(compileOpt_t) const;
    compilerParams like(compilerParams_t) const;
    targetRls      like(targetRelease_t) const;
    define         likeds(defines_t) const;
    incDir         likeds(incDir_t) const;
    tgtCcsid       like(tgtCcsid_t) const;
    srcCcsid       like(cvtCcsid_t) const;
  end-pi;

  // Command string accumulator.
  dcl-s cmd like(cmd_t);
  dcl-s srcType char(10);
  dcl-ds dbgViews likeds(sqlDbgViews_t);

  if (isStmf(srcStmf));
    srcType = uCase(getStmfType(srcStmf));
  else;
    srcType = uCase(getMemberType(srcFile.nm: srcFile.lib: srcMbr));
  endif;

  // source type determines the compile command
  select;
  // RPGLE
  when (srcType = MBR_RPGLE);
    cmd = 'CRTRPGMOD MODULE(' + serializeObjectName( testPgm ) + ') ';
    if (isStmf(srcStmf));
      cmd += 'SRCSTMF(' + serializeStmfPath( srcStmf ) + ') ';
    else;
      cmd += 'SRCFILE(' + serializeObjectName( srcFile ) + ') ';
      cmd += serializeValue( 'SRCMBR' : srcMbr );
    endif;
    // Also for a source member: CRTRPGMOD searches INCDIR for /COPY
    // files in the IFS, that are not found in the QSYS file system.
    cmd += serializeIncDir(incDir);
    cmd += serializeOptions( 'OPTION' : cOption );
    cmd += serializeValue( 'TGTRLS' : targetRls );
    cmd += serializeValue( 'DBGVIEW' : dbgView );
    cmd += serializeDefines(define);
    cmd += serializeTgtCcsid(tgtCcsid);

  // SQLRPGLE
  when (srcType = MBR_SQLRPGLE);
    cmd = 'CRTSQLRPGI OBJ(' + serializeObjectName( testPgm ) + ') ';
    if (isStmf(srcStmf));
      cmd += 'SRCSTMF(' + serializeStmfPath( srcStmf ) + ') ';
      // INCDIR of CRTSQLRPGI accepts only one directory and is not
      // passed to the compiler: the compiler gets all directories
      // with COMPILEOPT.
      cmd += serializeIncDir(incDir: 1);
    else;
      cmd += 'SRCFILE(' + serializeObjectName( srcFile ) + ') ';
      cmd += serializeValue( 'SRCMBR' : srcMbr );
    endif;
    cmd += serializeOptions( 'OPTION' : pOptions );
    cmd += serializeValue('OBJTYPE': '*MODULE');
    cmd += serializeValue( 'TGTRLS' : targetRls );
    dbgViews = getSqlDbgViews('CRTSQLRPGI': dbgView: compileOpt);
    cmd += serializeValue( 'DBGVIEW' : dbgViews.precompiler);

    if (isStmf(srcStmf));
      // Check, if parameter CVTCCSID is present (release level/PTF status)
      if (haveCvtCcsidParam('CRTSQLRPGI'));
        cmd += serializeCvtCcsid(tgtCcsid: srcCcsid);
      else;
        if (srcCcsid = 1208);
          sndEscapeMsgAboveCtlBdy(
            'Stream file with CCSID 1208 cannot be compiled, +
            because command CRTSQLRPGI does not support +
            parameter CVTCCSID. Install ' + getCvtCcsidPtfs() +
            ' and try again.');
        endif;
      endif;
    endif;

    if (pRpgPpOpt <> '*DEFAULT');
      cmd += serializeValue( 'RPGPPOPT' : pRpgPpOpt);
    endif;

    cmd += serializeCompileOpt(compileOpt: dbgViews.compiler: define: tgtCcsid:
                               incDir: cOption);

    // append arbitrary compile parameters
    cmd += serializeArbitraryParams(compilerParams);

  // something we don't know about yet
  other;
    cmd = 'RUCRTRPG: Unknown source member type';
  endsl;

  cmd = formatCommand(cmd);

  return cmd;

end-proc;


dcl-proc getCrtCblModCmd export;
  dcl-pi *n like(cmd_t);
    testpgm        likeds(object_t) const;
    srcFile        likeds(object_t) const;
    srcMbr         like(srcMbr_t.mbr) const;
    srcStmf        like(ifsStmf_t) const;
    cOption        likeds(options_t) const;
    dbgView        like(dbgView_t) const;
    pOptions       likeds(options_t) const;
    compileOpt     like(compileOpt_t) const;
    compilerParams like(compilerParams_t) const;
    targetRls      like(targetRelease_t) const;
    define         likeds(defines_t) const;
    incDir         likeds(incDir_t) const;
    tgtCcsid       like(tgtCcsid_t) const;
    srcCcsid       like(cvtCcsid_t) const;
  end-pi;

  // Command string accumulator.
  dcl-s cmd like(cmd_t);
  dcl-s srcType char(10);
  dcl-ds dbgViews likeds(sqlDbgViews_t);

  if (isStmf(srcStmf));
    srcType = uCase(getStmfType(srcStmf));
  else;
    srcType = uCase(getMemberType(srcFile.nm: srcFile.lib: srcMbr));
  endif;

  // source type determines the compile command
  select;
  // CBLLE
  when (srcType = MBR_CBLLE);
    // Create the module in the library of the test suite, not in the
    // current library.
    if (startsWith('*': testpgm.lib) or testpgm.lib = '');
      cmd = 'CRTCBLMOD MODULE(*PGMID) ';
    else;
      cmd = 'CRTCBLMOD MODULE(' + %trim(testpgm.lib) + '/*PGMID) ';
    endif;
    if (isStmf(srcStmf));
      cmd += 'SRCSTMF(' + serializeStmfPath( srcStmf ) + ') ';
      cmd += serializeIncDir(incDir);
    else;
      cmd += 'SRCFILE(' + serializeObjectName( srcFile ) + ') ';
      cmd += serializeValue( 'SRCMBR' : srcMbr );
    endif;
    cmd += serializeOptions( 'OPTION' : cOption );
    cmd += serializeValue( 'TGTRLS' : targetRls );
    cmd += serializeValue( 'DBGVIEW' : dbgView );
    cmd += serializeDefines(define);
    cmd += serializeTgtCcsid(tgtCcsid);

  // SQLCBLLE
  when (srcType = MBR_SQLCBLLE);
    cmd = 'CRTSQLCBLI OBJ(' + serializeObjectName( testpgm ) + ') ';
    if (isStmf(srcStmf));
      cmd += 'SRCSTMF(' + serializeStmfPath( srcStmf ) + ') ';
      // INCDIR of CRTSQLCBLI accepts only one directory: the compiler
      // gets all directories with COMPILEOPT.
      cmd += serializeIncDir(incDir: 1);
    else;
      cmd += 'SRCFILE(' + serializeObjectName( srcFile ) + ') ';
      cmd += serializeValue( 'SRCMBR' : srcMbr );
    endif;
    cmd += serializeOptions( 'OPTION' : pOptions );
    cmd += serializeValue('OBJTYPE': '*MODULE');
    cmd += serializeValue( 'TGTRLS' : targetRls );
    dbgViews = getSqlDbgViews('CRTSQLCBLI': dbgView: compileOpt);
    cmd += serializeValue( 'DBGVIEW' : dbgViews.precompiler);

    if (isStmf(srcStmf));
      // Check, if parameter CVTCCSID is present (release level/PTF status)
      if (haveCvtCcsidParam('CRTSQLCBLI'));
        cmd += serializeCvtCcsid(tgtCcsid: srcCcsid);
      else;
        if (srcCcsid = 1208);
          sndEscapeMsgAboveCtlBdy(
            'Stream file with CCSID 1208 cannot be compiled, +
            because command CRTSQLCBLI does not support +
            parameter CVTCCSID. Install ' + getCvtCcsidPtfs() +
            ' and try again.');
        endif;
      endif;
    endif;

    cmd += serializeCompileOpt(compileOpt: dbgViews.compiler: define: tgtCcsid:
                               incDir: cOption);

    // append arbitrary compile parameters
    cmd += serializeArbitraryParams(compilerParams);

  // something we don't know about yet
  other;
    cmd = 'RUCRTCBL: Unknown source member type';
  endsl;

  cmd = formatCommand(cmd);

  return cmd;

end-proc;


dcl-proc getDltModCmd;
  dcl-pi *n like(cmd_t) extproc(*dclcase);
    testPgm likeds(object_t) const;
  end-pi;

  // Command string accumulator.
  dcl-s cmd like(cmd_t);


  cmd = 'DLTMOD MODULE(' + serializeObjectName( testPgm ) + ') ';

  cmd = formatCommand(cmd);

  return cmd;

end-proc;


dcl-proc serializeObjectArray;
  dcl-pi *n like(serializedArray_t) extproc(*dclcase);
    headtoken like(headToken_t) const;
    array     likeds(objectArray_t) const;
  end-pi;

  // Serialized Object Array.
  dcl-s serialized like(serializedArray_t);
  // Counter.
  dcl-s i int(10);


  if array.size = 0;
  return '';
  endif;

  serialized = %trim(headtoken) + '(';

  for i = 1 to array.size;
    if (i >= 2);
      serialized += ' ';
    endif;
    serialized += serializeObjectName( array.object(i) );
  endfor;

  serialized += ') ';

return serialized;

end-proc;


dcl-proc serializeObjectName export;
  dcl-pi *n like(serializedObject_t);
    object likeds(object_t) const;
  end-pi;

  // Serialized object name.
  dcl-s serialized like(serializedObject_t) inz('');

  if object.lib <> *blank;
    serialized += %trim(object.lib) + '/';
  endif;

  serialized += %trim(object.nm);

  return serialized;

end-proc;


dcl-proc serializeStmfPath;
  dcl-pi *n like(serializedStmf_t) extproc(*dclcase);
    srcStmf like(ifsStmf_t) options(*varsize) const;
  end-pi;

  // Serialized object name.
  dcl-s serialized like(serializedStmf_t) inz('');

  serialized = addQuotes(%trim(srcStmf));

  return serialized;

end-proc;


dcl-proc serializeOptions;
  dcl-pi *n like(serializedOptions_t) extproc(*dclcase);
    headtoken like(headToken_t) const;
    options   likeds(options_t) const;
  end-pi;

  // Serialized Options.
  dcl-s serialized like(serializedOptions_t);
  // Counter.
  dcl-s i int(10);

  if options.size = 0;
    return '';
  endif;

  serialized = %trim(headtoken) + '(';

  for i = 1 to options.size;
    if (i >= 2);
      serialized += ' ';
    endif;
    serialized += %trim(options.option(i));
  endfor;

  if options.size > 0;
    serialized += ') ';
  endif;

  return serialized;

end-proc;


dcl-proc serializeDefines;
  dcl-pi *n like(serializedOptions_t) extproc(*dclcase);
    defines likeds(defines_t) const;
  end-pi;

  // Serialized Options.
  dcl-s serialized like(serializedOptions_t);
  // Counter.
  dcl-s i int(10);

  if defines.size = 0;
  return '';
  endif;

  serialized = 'DEFINE(';

  for i = 1 to defines.size;
    if (i >= 2);
      serialized += ' ';
    endif;
    serialized += %trim(defines.define(i));
  endfor;

  if defines.size > 0;
    serialized += ') ';
  endif;

  return serialized;

end-proc;


dcl-proc serializeTgtCcsid;
  dcl-pi *n like(serializedTgtCcsid_t) extproc(*dclcase);
    tgtCcsid like(tgtCcsid_t) const;
  end-pi;

  // Serialized Options.
  dcl-s serialized like(serializedTgtCcsid_t);

  if (tgtCcsid = 0);
    return '';
  endif;

  serialized = 'TGTCCSID(';

  select;
  when (tgtCcsid = -2);
    serialized += '*SRC';
  when (tgtCcsid = -1);
    serialized += '*JOB';
  other;
    serialized += %char(tgtCcsid);
  endsl;

  serialized += ') ';

  return serialized;

end-proc;


dcl-proc serializeCvtCcsid;
  dcl-pi *n like(serializedTgtCcsid_t) extproc(*dclcase);
    tgtCcsid like(tgtCcsid_t) const;
    cvtCcsid like(cvtCcsid_t) const;
  end-pi;

  // Serialized Options.
  dcl-s serialized like(serializedTgtCcsid_t);

  if (tgtCcsid = 0);
    return '';
  endif;

  serialized = 'CVTCCSID(';

  select;
  when (tgtCcsid = -2);
    serialized += %char(cvtCcsid);
  when (tgtCcsid = -1);
    serialized += '*JOB';
  other;
    serialized += %char(tgtCcsid);
  endsl;

  serialized += ') ';

  return serialized;

end-proc;


dcl-proc serializeIncDir;
  dcl-pi *n like(serializedIncDir_t) extproc(*dclcase);
    incDir  likeds(incDir_t) const;
    maxDirs int(10) const options(*nopass);
  end-pi;

  // Serialized Options.
  dcl-s serialized like(serializedIncDir_t);
  // Counter.
  dcl-s i int(10);
  // Number of directories to serialize.
  dcl-s numDirs int(10);


  if incDir.size = 1 and incDir.path(1) = '*NONE';
  return '';
  endif;

  numDirs = incDir.size;
  if (%parms() >= %parmnum(maxDirs) and maxDirs < numDirs);
    numDirs = maxDirs;
  endif;

  serialized = 'INCDIR(';

  for i = 1 to numDirs;
    if (i >= 2);
      serialized += ' ';
    endif;
    serialized += addQuotes(%trim(incDir.path(i)));
  endfor;

  if numDirs > 0;
    serialized += ') ';
  endif;

  return serialized;

end-proc;


///
// Returns *on, if the compile options contain the given parameter
// keyword followed by an opening parenthesis, e.g. 'INCDIR('.
// Upper and lower case are not distinguished.
///
dcl-proc containsParm;
  dcl-pi *n ind extproc(*dclcase);
    compileOpt like(compileOpt_t) const;
    parm       varchar(10) const;
  end-pi;

  return %scan(uCase(parm) + '(': uCase(compileOpt)) > 0;

end-proc;


///
// Returns parameter COMPILEOPT of CRTSQLRPGI and CRTSQLCBLI. The debug
// view for the compiler (see getSqlDbgViews()) is added, if any. DEFINE,
// TGTCCSID, INCDIR and OPTION are added, unless the compile options of
// the user already contain them.
///
dcl-proc serializeCompileOpt;
  dcl-pi *n like(serializedString_t) extproc(*dclcase);
    compileOpt like(compileOpt_t) const;
    dbgView    like(dbgView_t) const;
    define     likeds(defines_t) const;
    tgtCcsid   like(tgtCcsid_t) const;
    incDir     likeds(incDir_t) const;
    cOption    likeds(options_t) const;
  end-pi;

  // Compile options passed to the compiler.
  dcl-s compilerOpts like(compileOpt_t);

  if (compileOpt <> '');
    compilerOpts = %trim(removequotes(compileOpt)) + ' ';
  endif;
  compilerOpts += serializeValue( 'DBGVIEW' : dbgView );
  if (not containsParm(compileOpt: PARM_DEFINE));
    compilerOpts += serializeDefines(define);
  endif;
  if (not containsParm(compileOpt: PARM_TGTCCSID));
    compilerOpts += serializeTgtCcsid(tgtCcsid);
  endif;
  if (not containsParm(compileOpt: PARM_INCDIR));
    compilerOpts += serializeIncDir(incDir);
  endif;
  if (not containsParm(compileOpt: PARM_OPTION));
    compilerOpts += serializeOptions( 'OPTION' : cOption );
  endif;

  return serializeString( 'COMPILEOPT' : compilerOpts);

end-proc;


///
// Returns the debug views of an SQL source for the SQL precompiler and for
// the compiler. The precompiler passes its debug view to the compiler.
// Therefore a debug view, that the precompiler does not support (e.g.
// *COPY, or *LIST on a release without it), is passed to the compiler
// with COMPILEOPT and the precompiler gets DBGVIEW(*NONE). DBGVIEW of
// COMPILEOPT overrides the debug view and needs DBGVIEW(*NONE) too.
///
dcl-proc getSqlDbgViews;
  dcl-pi *n likeds(sqlDbgViews_t) extproc(*dclcase);
    command    char(10) const;
    dbgView    like(dbgView_t) const;
    compileOpt like(compileOpt_t) const;
  end-pi;

  dcl-ds dbgViews likeds(sqlDbgViews_t) inz;

  select;
  when (containsParm(compileOpt: PARM_DBGVIEW));
    dbgViews.precompiler = '*NONE';
  when (dbgView = '' or isParmValue(getParmCdml(command: PARM_DBGVIEW): dbgView));
    dbgViews.precompiler = dbgView;
  other;
    dbgViews.precompiler = '*NONE';
    dbgViews.compiler = dbgView;
  endsl;

  return dbgViews;

end-proc;


dcl-proc isParmValue export;
  dcl-pi *n ind;
    parmCdml varchar(32767) ccsid(*utf8) const;
    value    varchar(32) const;
  end-pi;

  // Allowed value of the parameter: <Value Val="*LIST" .../>
  dcl-s valueCdml varchar(48) ccsid(*utf8);

  valueCdml = 'Val="' + %trim(value) + '"';

  return %scan(valueCdml: parmCdml) > 0;

end-proc;


dcl-proc serializeString;
  dcl-pi *n like(serializedString_t) extproc(*dclcase);
    headtoken like(headToken_t) const;
    text      varchar(5000) options(*varsize) const;
  end-pi;

  // Serialized Options.
  dcl-s serialized like(serializedString_t);
  // Counter.
  dcl-s i int(10);

  if %len(%trimr(text)) = 0;
    return '';
  endif;

  if startsWith(QUOTE: %triml(text));
    serialized = %trim(headtoken) + '(' + text + ')';
    return serialized;
  endif;

  serialized = %trim(headtoken) + '(' + QUOTE;

  for i = 1 to %len(%trimr(text));
    serialized = serialized + %subst(text: i: 1);
    if %subst(text: i: 1) = QUOTE;
      serialized = serialized + QUOTE;
    endif;
  endfor;

  serialized = serialized + QUOTE + ') ';

  return serialized;

end-proc;


dcl-proc serializeValue;
  dcl-pi *n like(serializedString_t) extproc(*dclcase);
    headtoken char(10) const;
    value     like(string_t) const;
  end-pi;

  // Serialized Options.
  dcl-s serialized like(serializedString_t);

  if %len(%trim(value)) = 0;
    return '';
  endif;

  serialized = %trim(headtoken) + '(' + %trim(value) + ') ';

  return serialized;

end-proc;


dcl-proc serializeArbitraryParams;
  dcl-pi *n like(serializedString_t) extproc(*dclcase);
    value like(string_t) const;
  end-pi;

  // Serialized Options.
  dcl-s serialized like(serializedString_t);

  if %len(%trim(value)) = 0;
    return '';
  endif;

  serialized = %trim(value) + ' ';

  return serialized;

end-proc;


///
// Returns *on, if the command, that is found in the library list, supports
// parameter CVTCCSID. On 7.3 and 7.4 the parameter is added by the PTFs of
// the SQL pre-compiler (see getCvtCcsidPtfs()). The command definition is
// checked instead of the PTFs, because the PTFs may have been replaced by
// later PTFs, that were loaded instead of them.
///
dcl-proc haveCvtCcsidParam;
  dcl-pi *n ind extproc(*dclcase);
    command char(10) const;
  end-pi;

  return (getParmCdml(command: 'CVTCCSID') <> '');

end-proc;

///
// Returns the definition of a parameter of a command, that is found in the
// library list: the element <Parm Kwd="..."> ... </Parm> of the command
// definition (CDML), encoded in UTF-8. Returns an empty string, if the
// command or the parameter is not found.
///
dcl-proc getParmCdml;
  dcl-pi *n varchar(32767) ccsid(*utf8) extproc(*dclcase);
    command char(10) const;
    kwd     varchar(10) const;
  end-pi;

  dcl-c MAX_PARM_CDML 32767;

  dcl-ds dest0100 likeds(dest0100_t) inz;
  dcl-ds apiinfo likeds(cmdd0100_t) inz;
  dcl-ds cmdd0100 likeds(cmdd0100_t) based(pCmdd0100);
  dcl-s rcvVar char(16000000) based(pCmdd0100);
  dcl-s cdml char(16000000) ccsid(*utf8) based(pCdml);
  dcl-s cdmlLen int(10);
  dcl-s parmStart varchar(32) ccsid(*utf8);
  dcl-s parmEnd varchar(8) ccsid(*utf8) inz('</Parm>');
  dcl-s start int(10);
  dcl-s end int(10);
  dcl-s len int(10);
  dcl-s parmCdml varchar(32767) ccsid(*utf8);
  dcl-ds errCode likeds(errorCode_t) inz(*likeds);

  dest0100.lenRcvVar = %size(apiinfo);
  QCDRCMDD(command + '*LIBL': dest0100: 'DEST0100': apiinfo: 'CMDD0100': errCode);
  if (errCode.bytAvl > 0);
    return '';
  endif;

  pCmdd0100 = MemMgr_alloc(apiinfo.bytAvl: 'pCmdd0100');

  dest0100.lenRcvVar = apiinfo.bytAvl;
  QCDRCMDD(command + '*LIBL': dest0100: 'DEST0100': rcvVar: 'CMDD0100': errCode);
  if (errCode.bytAvl > 0);
    MemMgr_dealloc(pCmdd0100: 'pCmdd0100');
    return '';
  endif;

  // The CDML is returned in UTF-8: <Parm Kwd="CVTCCSID" ...> ... </Parm>
  pCdml = pCmdd0100 + %size(cmdd0100);
  cdmlLen = apiinfo.bytAvl - %size(cmdd0100);
  if (cmdd0100.bytRet < cdmlLen);
    cdmlLen = cmdd0100.bytRet;
  endif;

  parmStart = '<Parm Kwd="' + %trim(kwd) + '"';
  start = %scan(parmStart: %subst(cdml: 1: cdmlLen));
  if (start > 0);
    end = %scan(parmEnd: %subst(cdml: 1: cdmlLen): start);
    if (end = 0);
      len = cdmlLen - start + 1;
    else;
      len = end + %len(parmEnd) - start;
    endif;
    if (len > MAX_PARM_CDML);
      len = MAX_PARM_CDML;
    endif;
    parmCdml = %subst(cdml: start: len);
  endif;

  MemMgr_dealloc(pCmdd0100: 'pCmdd0100');

  return parmCdml;

end-proc;

///
// Returns the PTFs of the SQL pre-compiler, that add parameter CVTCCSID to
// the commands CRTSQLRPGI and CRTSQLCBLI on 7.3 and 7.4.
///
dcl-proc getCvtCcsidPtfs;
  dcl-pi *n varchar(64) extproc(*dclcase);
  end-pi;

  select;
  when (OS_getVersion() = 'V7R3M0');
    return 'PTFs SI70935, SI70936 and SI70937';
  when (OS_getVersion() = 'V7R4M0');
    return 'PTFs SI70941, SI70942 and SI70943';
  other;
    return 'missing PTFs';
  endsl;

end-proc;

