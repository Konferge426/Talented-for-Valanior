# Offline tests

Run from the repository root with Python 3 and libluajit-5.1.so.2 installed:

```sh
python3 tests/run_lua.py tests/test_integration.lua
python3 tests/run_lua.py tests/test_codec.lua
python3 tests/run_lua.py tests/test_runes.lua
```

The optional native-catalogue integration test requires a locally available ValaniorDatabase.lua from your own installed client, not distributed here: set VALANIOR_RUNE_DB to its path and run tests/test_runes_integration.lua using the same runner. All tests use mock game APIs, not a live game connection.
