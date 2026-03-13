local Shaders = {}

-- Shader de congelado: desatura + tinte azul/cyan
Shaders.frozen = love.graphics.newShader([[
  extern number intensity; // 0.0 = normal, 1.0 = full frozen

  vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
    vec4 pixel = Texel(tex, tc) * color;
    
    // Calcular luminosidad (escala de grises)
    float gray = dot(pixel.rgb, vec3(0.299, 0.587, 0.114));
    
    // Color azul hielo
    vec3 iceColor = vec3(0.6, 0.85, 1.0);
    
    // Mezclar: menos desaturación + más tinte azul
    vec3 desaturated = mix(pixel.rgb, vec3(gray), intensity * 0.3);
    vec3 frozen = mix(desaturated, iceColor * gray * 1.5, intensity * 0.6);
    
    return vec4(frozen, pixel.a);
  }
]])

-- Shader de quemado: tinte rojo/naranja
Shaders.burn = love.graphics.newShader([[
  extern number intensity;

  vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
    vec4 pixel = Texel(tex, tc) * color;
    
    float gray = dot(pixel.rgb, vec3(0.299, 0.587, 0.114));
    
    // Color fuego naranja/rojo
    vec3 fireColor = vec3(1.0, 0.4, 0.1);
    
    vec3 desaturated = mix(pixel.rgb, vec3(gray), intensity * 0.2);
    vec3 burned = mix(desaturated, fireColor * gray * 1.5, intensity * 0.5);
    
    return vec4(burned, pixel.a);
  }
]])

-- Shader de envenenado: tinte verde
Shaders.poison = love.graphics.newShader([[
  extern number intensity;

  vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
    vec4 pixel = Texel(tex, tc) * color;
    
    float gray = dot(pixel.rgb, vec3(0.299, 0.587, 0.114));
    
    // Color veneno verde
    vec3 poisonColor = vec3(0.3, 0.9, 0.2);
    
    vec3 desaturated = mix(pixel.rgb, vec3(gray), intensity * 0.3);
    vec3 poisoned = mix(desaturated, poisonColor * gray * 1.4, intensity * 0.5);
    
    return vec4(poisoned, pixel.a);
  }
]])

-- Shader de debilitado: gris/desaturado
Shaders.weaken = love.graphics.newShader([[
  extern number intensity;

  vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
    vec4 pixel = Texel(tex, tc) * color;
    
    // Calcular luminosidad (escala de grises)
    float gray = dot(pixel.rgb, vec3(0.299, 0.587, 0.114));
    
    // Tinte gris oscuro
    vec3 grayColor = vec3(0.5);
    
    // Mucha desaturación (casi blanco y negro total) y oscurecido
    vec3 weakened = mix(pixel.rgb, vec3(gray) * 0.6, intensity * 1.0);
    
    return vec4(weakened, pixel.a);
  }
]])

-- Shader de viñeta (oscurecer bordes)
Shaders.vignette = love.graphics.newShader([[
  extern vec2 screen_res;
  extern number intensity;
  extern number radius;
  extern number softness;

  vec4 effect(vec4 color, Image texture, vec2 tc, vec2 sc)
  {
      vec2 uv = sc / screen_res;
      float dist = distance(uv, vec2(0.5));
      
      // vignette será 1.0 en el centro y 0.0 en los bordes
      float vignette = smoothstep(radius + softness, radius, dist);
      
      // Devolvemos negro con alpha inversamente proporcional a vignette
      return vec4(0.0, 0.0, 0.0, (1.0 - vignette) * intensity);
  }
]])

-- Shader blanco para efecto de invocación
Shaders.white = love.graphics.newShader([[
  extern number intensity;

  vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
    vec4 pixel = Texel(tex, tc) * color;
    vec3 white = vec3(1.0, 1.0, 1.0);
    vec3 result = mix(pixel.rgb, white, intensity);
    return vec4(result, pixel.a);
  }
]])

return Shaders
