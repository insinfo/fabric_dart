// Port of fabric.js `src/filters/shaders/baseFilter.ts`.

const String highPsourceCode = '''precision highp float''';

const String identityFragmentShader = '''
    $highPsourceCode;
    varying vec2 vTexCoord;
    uniform sampler2D uTexture;
    void main() {
      gl_FragColor = texture2D(uTexture, vTexCoord);
    }''';

const String vertexSource = '''
    attribute vec2 aPosition;
    varying vec2 vTexCoord;
    void main() {
      vTexCoord = aPosition;
      gl_Position = vec4(aPosition * 2.0 - 1.0, 0.0, 1.0);
    }''';
