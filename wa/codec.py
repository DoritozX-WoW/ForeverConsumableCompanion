"""Export and round-trip the generated definitions with the host codecs."""
import hashlib
from lupa.lua51 import LuaRuntime


def export(data, libs, output):
    lua = LuaRuntime(encoding=None, unpack_returned_tuples=True)
    ls = lua.execute((libs / 'LibSerialize/LibSerialize.lua').read_bytes())
    ld = lua.execute((libs / 'LibDeflate/LibDeflate.lua').read_bytes())

    def table(x):
        if isinstance(x, dict):
            t = lua.table()
            for k, v in x.items():
                t[int(k) if isinstance(k, str) and k.isdigit() else table(k)] = table(v)
            return t
        if isinstance(x, str):
            return x.encode('utf-8')
        return x

    def plain(x):
        if hasattr(x, 'items'):
            return {plain(k): plain(v) for k, v in x.items()}
        return x.decode('utf-8') if isinstance(x, bytes) else x

    roots = [a for a in data.values() if not a.get('parent')]
    assert len(roots) == 1
    assert len({a['uid'] for a in data.values()}) == len(data)
    compile_lua = lua.eval(b'function(s)local f,e=loadstring(s);return f~=nil,e end')
    def check_code(node):
        if not isinstance(node, dict):
            return
        for k, v in node.items():
            if k in ('custom', 'customOnLoad', 'customOnUnload') and isinstance(v, str) and v.strip():
                code = 'return ' + v if v.lstrip().startswith('function') else v
                ok, error = compile_lua(code.encode())
                assert ok, error
            elif isinstance(v, dict):
                check_code(v)
    for a in data.values():
        if a.get('parent'):
            assert a['parent'] in data
        for child in a.get('controlledChildren', {}).values():
            assert data[child]['parent'] == a['id']
        check_code(a)
    payload = table({'m':'d', 'd': roots[0], 'c': {i:a for i,a in enumerate((a for a in data.values() if a is not roots[0]),1)}, 'v':2000, 's':'1.4.22'})
    raw = ls.SerializeEx(ls, table({'errorOnUnserializableType':False}), payload)
    compressed = ld.CompressDeflate(ld, raw, table({'level':9}))
    if isinstance(compressed, tuple):
        compressed = compressed[0]
    encoded = b'!WA:2!' + ld.EncodeForPrint(ld, compressed)
    decoded = ld.DecompressDeflate(ld, ld.DecodeForPrint(ld, encoded[6:]))
    if isinstance(decoded, tuple):
        decoded = decoded[0]
    ok, restored = ls.Deserialize(ls, decoded)
    assert ok and plain(restored) == plain(payload)
    # Also run the addon's own chat-import decoder, including its envelope parser.
    source = (libs.parent / 'Transmission.lua').read_bytes()
    start = source.index(b'function StringToTable(inString, fromChat)')
    end = source.index(b'Private.StringToTable = StringToTable', start)
    lua.globals()[b'LibDeflate'] = ld
    lua.globals()[b'LibSerialize'] = ls
    lua.execute(source[start:end])
    assert plain(lua.globals()[b'StringToTable'](encoded, True)) == plain(payload)
    output.write_bytes(encoded + b'\n')
    print(f'已校验 {len(data)} 个节点、Lua 语法、父子引用和导入编码往返。SHA-256：', hashlib.sha256(output.read_bytes()).hexdigest())
