// Julgadora em miniatura WASM do poe2-stockfish-ai: nucleo em Nim puro
// (fonte/wasm.nim) compilado Nim -> C -> wasm32 -msimd128 (609 bytes,
// embutido em base64 porque o Pages deste repo publica a pasta docs/
// direto). Reserva (fallback): o mesmo algoritmo em JS, mesmo checksum.
// Avaliacoes sinteticas de 64 caracteristicas com pesos ternarios;
// nao sao builds completas nem a montadora real.
(function () {
  var B64 = "AGFzbQEAAAABCQJgAX8Bf2AAAAMDAgABBQMBAAEHHAIGbWVtb3J5AgAPYmVuY2hfanVsZ2Fkb3JhAAAK4wEC3QEBCH8CQCAAQQFODQBBAA8LQQAhAUEAIQICQANAQQEhAyACQQFqIgJBsfPd8XlsQbnz3fF5cyEEQcAAIQVBACEGQQAhBwNAIARBDXQgBHMiBEERdiAEcyIEQQV0IARzIgRBGHYgBiADQQNuQQNsa2wiCEEASCAHIAhqIgggB0hHDQIgA0EFaiEDIAZBBWohBiAIIQcgBUF/aiIFDQALIAhBgIABaiIEIAhIDQEgBEGx893xeWwgAWoiBEEHdCAEcyEBIAIgAEcNAAsgAUH/////B3EPCxCBgICAAEEACwIACwA1BG5hbWUACwpiZW5jaC53YXNtASECAA9iZW5jaF9qdWxnYWRvcmEBDXJhaXNlT3ZlcmZsb3cAZwlwcm9kdWNlcnMBDHByb2Nlc3NlZC1ieQEMVWJ1bnR1IGNsYW5nQDIzLjEuOCAoKysyMDI2MTIwMTA3NDAyNSswN2QxZWVkNzgzZjMtMX5leHAxfjIwMjYxMjAxMTk0MDM2LjEwNCkAnQEPdGFyZ2V0X2ZlYXR1cmVzCSsLYnVsay1tZW1vcnkrD2J1bGstbWVtb3J5LW9wdCsWY2FsbC1pbmRpcmVjdC1vdmVybG9uZysKbXVsdGl2YWx1ZSsPbXV0YWJsZS1nbG9iYWxzKxNub250cmFwcGluZy1mcHRvaW50Kw9yZWZlcmVuY2UtdHlwZXMrCHNpZ24tZXh0KwdzaW1kMTI4";
  var RODADAS = 50000; // avaliacoes sinteticas por lado
  function benchJs(rodadas) {
    var soma = 0;
    for (var r = 0; r < rodadas; r++) {
      var x = (0x9E3779B9 ^ Math.imul(r + 1, 2654435761)) >>> 0;
      var nota = 0;
      for (var i = 0; i < 64; i++) {
        x ^= x << 13; x >>>= 0; x ^= x >>> 17; x ^= x << 5; x >>>= 0;
        var ativacao = x >>> 24;
        var peso = ((i * 5 + 1) % 3) - 1;
        nota += peso * ativacao;
      }
      soma = (soma + Math.imul(nota + 16384, 2654435761)) >>> 0;
      soma = (soma ^ (soma << 7)) >>> 0;
    }
    return soma & 0x7FFFFFFF;
  }
  function fmt(n, casas) { return n.toFixed(casas).replace(".", ","); }
  async function rodar() {
    var saida = document.getElementById("wasm-resultado");
    var botao = document.getElementById("wasm-rodar");
    botao.disabled = true; saida.textContent = "Medindo no seu navegador...";
    await new Promise(function (res) { setTimeout(res, 30); });
    var linhas = [], somaW = null;
    try {
      var bytes = Uint8Array.from(atob(B64), function (c) { return c.charCodeAt(0); });
      var inst = (await WebAssembly.instantiate(bytes, {})).instance;
      var f = inst.exports.bench_julgadora;
      f(100); // aquece
      var t0 = performance.now(); somaW = f(RODADAS); var msW = performance.now() - t0;
      linhas.push("WASM (Nim): " + fmt(msW, 1) + " ms · " + fmt(RODADAS / (msW / 1000), 0) + " avaliações sintéticas/s · checksum " + somaW);
    } catch (e) {
      linhas.push("WASM indisponível neste navegador — usando só a reserva JS.");
    }
    benchJs(100);
    var t1 = performance.now(); var somaJ = benchJs(RODADAS); var msJ = performance.now() - t1;
    linhas.push("Reserva JS: " + fmt(msJ, 1) + " ms · " + fmt(RODADAS / (msJ / 1000), 0) + " avaliações sintéticas/s · checksum " + somaJ);
    if (somaW !== null) linhas.push(somaW === somaJ ? "Checksums iguais: WASM e JS calcularam a mesma coisa." : "ATENÇÃO: checksums diferentes!");
    linhas.push("Escala de brinquedo: 64 características sintéticas por avaliação, pesos ternários -1/0/+1. Não são builds completas.");
    saida.textContent = linhas.join("\n");
    botao.disabled = false;
  }
  var botao = document.getElementById("wasm-rodar");
  if (botao) botao.addEventListener("click", rodar);
})();
