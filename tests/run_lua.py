import ctypes as C, pathlib, sys
lua=C.CDLL('libluajit-5.1.so.2'); P=C.c_void_p
for n,args,r in [('luaL_newstate',[],P),('luaL_openlibs',[P],None),('luaL_loadfile',[P,C.c_char_p],C.c_int),('lua_pcall',[P,C.c_int,C.c_int,C.c_int],C.c_int),('lua_tolstring',[P,C.c_int,P],C.c_char_p),('lua_close',[P],None)]:
 f=getattr(lua,n); f.argtypes=args; f.restype=r
L=lua.luaL_newstate();lua.luaL_openlibs(L)
try:
 for p in sys.argv[1:]:
  e=lua.luaL_loadfile(L,str(pathlib.Path(p)).encode()); e=e or lua.lua_pcall(L,0,0,0)
  if e: raise SystemExit(lua.lua_tolstring(L,-1,None).decode())
finally: lua.lua_close(L)
