import re, sys
p = sys.argv[1]; s = open(p, encoding='utf-8').read()
uusi = """if (t.includes('#define BASE_PASS') && !t.includes('#define DISABLE_LIGHTMAP'))
			t = '#version 300 es\\n' + (this.getShaderParameter(s, this.SHADER_TYPE) === this.VERTEX_SHADER
				? 'void main() { gl_Position = vec4(2.0); }' : 'precision lowp float; out vec4 v; void main() { v = vec4(0.0); }');"""
s, n = re.subn(r"if \(t\.includes\('#define BASE_PASS'\).*?;'\);", lambda m: uusi, s, count=1)
assert n == 1
open(p, 'w', encoding='utf-8', newline='\n').write(s)
