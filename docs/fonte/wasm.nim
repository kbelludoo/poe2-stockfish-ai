# Julgadora em miniatura do site poe2-stockfish-ai (Nim puro -> C -> wasm32 -msimd128).
# Cada rodada e uma avaliacao SINTETICA: 64 caracteristicas geradas por
# xorshift pontuadas por pesos ternarios (-1/0/+1) fixos, como a julgadora
# ternaria do projeto, em escala de brinquedo. NAO e a montadora real,
# nao monta build completa e nao usa dado do jogo.
# Sem alocacao, sem libc: standalone.
# Compilar:
#   nim c --cpu:wasm32 --os:standalone --cc:clang -d:release --mm:arc \
#     --threads:off --exceptions:goto --noMain:on --compileOnly \
#     --nimcache:nimcache wasm.nim
#   clang --target=wasm32 -O3 -msimd128 -nostdlib -I<nim>/lib \
#     -Wl,--no-entry -Wl,--export=bench_julgadora -o bench.wasm nimcache/*.c
# O mesmo algoritmo roda em JS como reserva (fallback) na pagina;
# os dois tem que devolver o mesmo checksum.
proc benchJulgadora*(rodadas: cint): cint {.exportc: "bench_julgadora".} =
  var soma: uint32 = 0
  var r: int32 = 0
  while r < rodadas:
    var x: uint32 = 0x9E3779B9'u32 xor uint32(r + 1) * 2654435761'u32
    var nota: int32 = 0
    var i = 0
    while i < 64:
      x = x xor (x shl 13); x = x xor (x shr 17); x = x xor (x shl 5)
      let ativacao = int32(x shr 24)  # caracteristica sintetica 0..255
      let peso = int32((i * 5 + 1) mod 3) - 1  # peso ternario -1/0/+1
      nota += peso * ativacao
      inc i
    soma += uint32(nota + 16384) * 2654435761'u32
    soma = soma xor (soma shl 7)
    inc r
  result = cint(soma and 0x7FFFFFFF'u32)
