import 'dart:convert';
import 'dart:io';

/// Loads a sample answer copied from the server contract
/// (`docs/integrations/fenna-api-structure.md`), e.g. `sync.json`.
Object? contractFixture(String name) =>
    jsonDecode(File('test/fixtures/nmd_contract/$name').readAsStringSync());
