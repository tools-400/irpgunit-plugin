**free

//  Change Object Description (QLICOBJD) API
dcl-pr qlicobjd extpgm('QLICOBJD');
  rtnLib    char(10);
  qObj      char(20) const;
  type      char(10) const;
  chgObjInf char(32767) options(*varsize) const;
  errcode   char(32767) options(*varsize) const;
end-pr;
