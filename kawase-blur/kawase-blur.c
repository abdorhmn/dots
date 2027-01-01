#define _POSIX_C_SOURCE 200809L
#include <EGL/egl.h>
#include <GLES3/gl3.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static const char *QUAD_VS =
    "#version 300 es\n"
    "layout(location = 0) in vec2 aPos;\n"
    "layout(location = 1) in vec2 aUv;\n"
    "out vec2 vUv;\n"
    "void main() {\n"
    "  vUv = aUv;\n"
    "  gl_Position = vec4(aPos, 0.0, 1.0);\n"
    "}\n";

static const char *DOWNSAMPLE_FS =
    "#version 300 es\n"
    "precision mediump float;\n"
    "in vec2 vUv;\n"
    "uniform sampler2D uTex;\n"
    "uniform vec2 uHalfpixel;\n"
    "uniform float uOffset;\n"
    "out vec4 fragColor;\n"
    "void main() {\n"
    "  vec2 hp = uHalfpixel * uOffset;\n"
    "  vec4 sum = texture(uTex, vUv) * 4.0;\n"
    "  sum += texture(uTex, vUv - hp);\n"
    "  sum += texture(uTex, vUv + hp);\n"
    "  sum += texture(uTex, vUv + vec2(hp.x, -hp.y));\n"
    "  sum += texture(uTex, vUv - vec2(hp.x, -hp.y));\n"
    "  fragColor = sum / 8.0;\n"
    "}\n";

static const char *UPSAMPLE_FS =
    "#version 300 es\n"
    "precision mediump float;\n"
    "in vec2 vUv;\n"
    "uniform sampler2D uTex;\n"
    "uniform vec2 uHalfpixel;\n"
    "uniform float uOffset;\n"
    "out vec4 fragColor;\n"
    "void main() {\n"
    "  vec2 hp = uHalfpixel * uOffset;\n"
    "  vec4 sum = texture(uTex, vUv + vec2(-hp.x * 2.0, 0.0));\n"
    "  sum += texture(uTex, vUv + vec2(-hp.x, hp.y)) * 2.0;\n"
    "  sum += texture(uTex, vUv + vec2(0.0, hp.y * 2.0));\n"
    "  sum += texture(uTex, vUv + vec2(hp.x, hp.y)) * 2.0;\n"
    "  sum += texture(uTex, vUv + vec2(hp.x * 2.0, 0.0));\n"
    "  sum += texture(uTex, vUv + vec2(hp.x, -hp.y)) * 2.0;\n"
    "  sum += texture(uTex, vUv + vec2(0.0, -hp.y * 2.0));\n"
    "  sum += texture(uTex, vUv + vec2(-hp.x, -hp.y)) * 2.0;\n"
    "  fragColor = sum / 12.0;\n"
    "}\n";

static const char *FINISH_FS =
    "#version 300 es\n"
    "precision mediump float;\n"
    "in vec2 vUv;\n"
    "uniform sampler2D uTex;\n"
    "uniform float uBright;\n"
    "uniform float uSat;\n"
    "uniform float uContrast;\n"
    "out vec4 fragColor;\n"
    "void main() {\n"
    "  vec3 c = texture(uTex, vUv).rgb * uBright;\n"
    "  float luma = dot(c, vec3(0.2126, 0.7152, 0.0722));\n"
    "  c = mix(vec3(luma), c, uSat);\n"
    "  c = (c - 0.5) * uContrast + 0.5;\n"
    "  fragColor = vec4(clamp(c, 0.0, 1.0), 1.0);\n"
    "}\n";

static GLuint compile_shader(GLenum type, const char *src) {
    GLuint s = glCreateShader(type);
    glShaderSource(s, 1, &src, NULL);
    glCompileShader(s);
    GLint ok = 0;
    glGetShaderiv(s, GL_COMPILE_STATUS, &ok);
    if (!ok) {
        char log[1024];
        glGetShaderInfoLog(s, sizeof(log), NULL, log);
        fprintf(stderr, "Shader error: %s\n", log);
        exit(1);
    }
    return s;
}

static GLuint make_program(const char *fs_src) {
    GLuint vs = compile_shader(GL_VERTEX_SHADER, QUAD_VS);
    GLuint fs = compile_shader(GL_FRAGMENT_SHADER, fs_src);
    GLuint p = glCreateProgram();
    glAttachShader(p, vs);
    glAttachShader(p, fs);
    glLinkProgram(p);
    GLint ok = 0;
    glGetProgramiv(p, GL_LINK_STATUS, &ok);
    if (!ok) {
        char log[1024];
        glGetProgramInfoLog(p, sizeof(log), NULL, log);
        fprintf(stderr, "Link error: %s\n", log);
        exit(1);
    }
    glDeleteShader(vs);
    glDeleteShader(fs);
    return p;
}

static void create_fbo(int w, int h, GLuint *fbo, GLuint *tex) {
    glGenTextures(1, tex);
    glBindTexture(GL_TEXTURE_2D, *tex);
    glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA8, w, h, 0, GL_RGBA, GL_UNSIGNED_BYTE, NULL);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);

    glGenFramebuffers(1, fbo);
    glBindFramebuffer(GL_FRAMEBUFFER, *fbo);
    glFramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, *tex, 0);
}

static void read_exact(FILE *fp, void *dst, size_t bytes) {
    size_t got = fread(dst, 1, bytes, fp);
    if (got != bytes) {
        fprintf(stderr, "Short read: got %zu of %zu bytes\n", got, bytes);
        exit(1);
    }
}

int main(int argc, char **argv) {
    int w = 1280, h = 1024, passes = 3;
    float offset = 2.5f; /* ~size 5 feel */
    float bright = 0.8172f, sat = 1.1696f, contrast = 0.92f;

    for (int i = 1; i < argc; i++) {
        if (!strcmp(argv[i], "--width") && i + 1 < argc) w = atoi(argv[++i]);
        else if (!strcmp(argv[i], "--height") && i + 1 < argc) h = atoi(argv[++i]);
        else if (!strcmp(argv[i], "--passes") && i + 1 < argc) passes = atoi(argv[++i]);
        else if (!strcmp(argv[i], "--offset") && i + 1 < argc) offset = strtof(argv[++i], NULL);
        else if (!strcmp(argv[i], "--bright") && i + 1 < argc) bright = strtof(argv[++i], NULL);
        else if (!strcmp(argv[i], "--sat") && i + 1 < argc) sat = strtof(argv[++i], NULL);
        else if (!strcmp(argv[i], "--contrast") && i + 1 < argc) contrast = strtof(argv[++i], NULL);
    }
    if (passes < 1) passes = 1;
    if (passes > 6) passes = 6;

    size_t pixels = (size_t)w * (size_t)h;
    unsigned char *rgba = malloc(pixels * 4);
    if (!rgba) return 1;
    read_exact(stdin, rgba, pixels * 4);

    EGLDisplay dpy = eglGetDisplay(EGL_DEFAULT_DISPLAY);
    if (dpy == EGL_NO_DISPLAY || !eglInitialize(dpy, NULL, NULL)) {
        fprintf(stderr, "EGL init failed\n");
        return 1;
    }
    eglBindAPI(EGL_OPENGL_ES_API);

    EGLConfig cfg;
    EGLint ncfg = 0;
    EGLint cfg_attribs[] = {
        EGL_SURFACE_TYPE, EGL_PBUFFER_BIT,
        EGL_RENDERABLE_TYPE, EGL_OPENGL_ES3_BIT,
        EGL_NONE
    };
    eglChooseConfig(dpy, cfg_attribs, &cfg, 1, &ncfg);

    EGLint ctx_attribs[] = { EGL_CONTEXT_CLIENT_VERSION, 3, EGL_NONE };
    EGLContext ctx = eglCreateContext(dpy, cfg, EGL_NO_CONTEXT, ctx_attribs);
    EGLint pb_attribs[] = { EGL_WIDTH, 16, EGL_HEIGHT, 16, EGL_NONE };
    EGLSurface surf = eglCreatePbufferSurface(dpy, cfg, pb_attribs);
    eglMakeCurrent(dpy, surf, surf, ctx);

    float quad[] = {
        -1.f, -1.f, 0.f, 0.f,
         1.f, -1.f, 1.f, 0.f,
        -1.f,  1.f, 0.f, 1.f,
         1.f,  1.f, 1.f, 1.f,
    };
    GLuint vao, vbo;
    glGenVertexArrays(1, &vao);
    glGenBuffers(1, &vbo);
    glBindVertexArray(vao);
    glBindBuffer(GL_ARRAY_BUFFER, vbo);
    glBufferData(GL_ARRAY_BUFFER, sizeof(quad), quad, GL_STATIC_DRAW);
    glEnableVertexAttribArray(0);
    glVertexAttribPointer(0, 2, GL_FLOAT, GL_FALSE, 4 * sizeof(float), (void *)0);
    glEnableVertexAttribArray(1);
    glVertexAttribPointer(1, 2, GL_FLOAT, GL_FALSE, 4 * sizeof(float), (void *)(2 * sizeof(float)));

    GLuint prog_down = make_program(DOWNSAMPLE_FS);
    GLuint prog_up   = make_program(UPSAMPLE_FS);
    GLuint prog_fin  = make_program(FINISH_FS);

    GLuint src_tex;
    glGenTextures(1, &src_tex);
    glBindTexture(GL_TEXTURE_2D, src_tex);
    glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA8, w, h, 0, GL_RGBA, GL_UNSIGNED_BYTE, rgba);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);

    int *mw = calloc((size_t)passes + 1, sizeof(int));
    int *mh = calloc((size_t)passes + 1, sizeof(int));
    GLuint *fbos = calloc((size_t)passes + 1, sizeof(GLuint));
    GLuint *texs = calloc((size_t)passes + 1, sizeof(GLuint));

    mw[0] = w; mh[0] = h;
    create_fbo(w, h, &fbos[0], &texs[0]);
    for (int i = 1; i <= passes; i++) {
        mw[i] = mw[i - 1] / 2 > 1 ? mw[i - 1] / 2 : 1;
        mh[i] = mh[i - 1] / 2 > 1 ? mh[i - 1] / 2 : 1;
        create_fbo(mw[i], mh[i], &fbos[i], &texs[i]);
    }

    glDisable(GL_DEPTH_TEST);
    glBindVertexArray(vao);

    /* Downsample chain */
    glUseProgram(prog_down);
    glUniform1i(glGetUniformLocation(prog_down, "uTex"), 0);
    glUniform1f(glGetUniformLocation(prog_down, "uOffset"), offset);
    GLuint cur_tex = src_tex;
    for (int i = 1; i <= passes; i++) {
        glBindFramebuffer(GL_FRAMEBUFFER, fbos[i]);
        glViewport(0, 0, mw[i], mh[i]);
        glActiveTexture(GL_TEXTURE0);
        glBindTexture(GL_TEXTURE_2D, cur_tex);
        glUniform2f(glGetUniformLocation(prog_down, "uHalfpixel"), 0.5f / mw[i - 1], 0.5f / mh[i - 1]);
        glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
        cur_tex = texs[i];
    }

    /* Upsample chain */
    glUseProgram(prog_up);
    glUniform1i(glGetUniformLocation(prog_up, "uTex"), 0);
    glUniform1f(glGetUniformLocation(prog_up, "uOffset"), offset);
    for (int i = passes - 1; i >= 0; i--) {
        glBindFramebuffer(GL_FRAMEBUFFER, fbos[i]);
        glViewport(0, 0, mw[i], mh[i]);
        glActiveTexture(GL_TEXTURE0);
        glBindTexture(GL_TEXTURE_2D, cur_tex);
        glUniform2f(glGetUniformLocation(prog_up, "uHalfpixel"), 0.5f / mw[i + 1], 0.5f / mh[i + 1]);
        glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
        cur_tex = texs[i];
    }

    /* Final finish pass into fbos[0] */
    GLuint out_fbo, out_tex;
    create_fbo(w, h, &out_fbo, &out_tex);
    glBindFramebuffer(GL_FRAMEBUFFER, out_fbo);
    glViewport(0, 0, w, h);
    glUseProgram(prog_fin);
    glActiveTexture(GL_TEXTURE0);
    glBindTexture(GL_TEXTURE_2D, texs[0]);
    glUniform1i(glGetUniformLocation(prog_fin, "uTex"), 0);
    glUniform1f(glGetUniformLocation(prog_fin, "uBright"), bright);
    glUniform1f(glGetUniformLocation(prog_fin, "uSat"), sat);
    glUniform1f(glGetUniformLocation(prog_fin, "uContrast"), contrast);
    glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);

    glReadPixels(0, 0, w, h, GL_RGBA, GL_UNSIGNED_BYTE, rgba);
    fwrite(rgba, 1, pixels * 4, stdout);

    free(rgba);
    free(mw); free(mh); free(fbos); free(texs);
    eglTerminate(dpy);
    return 0;
}
