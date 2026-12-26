**free
/if not defined(MEMCPY)
/define MEMCPY

// memcpy() -- Copy Bytes
//    The behavior is undefined if copying takes place
//    between objects that overlap.
//    The memcpy() function returns a pointer to dest.
dcl-pr memcpy pointer extproc('memcpy');
  i_pDest pointer options(*string) value;
  i_pSrc  pointer options(*string) value;
  i_count uns(10) value;
end-pr;

/endif
