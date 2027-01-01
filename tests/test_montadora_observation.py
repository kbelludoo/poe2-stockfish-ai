"""Real montadora process, synthetic input fixture. No network, PoB or training."""
import json, pathlib, subprocess, sys, tempfile
binary = pathlib.Path(sys.argv[1]).resolve()
old = pathlib.Path(sys.argv[2]).resolve() if len(sys.argv)>2 else None
fixture = pathlib.Path(__file__).with_name("fixture_montadora.py")
with tempfile.TemporaryDirectory() as td:
    root = pathlib.Path(td)
    subprocess.run([sys.executable,str(fixture),str(root)],check=True)
    def run(exe, name):
        work = root/name;work.mkdir()
        out = work/"out"
        result = subprocess.run([str(exe),f"--manifesto={root/'manifest.txt'}",f"--vocab={root/'vocab.json'}",
            f"--pesos={root/'weights.bin'}",f"--ancora-arquivo={root/'ancora.txt'}","--ancora-nome=Fixture Anchor",
            "--ancora-slot=Helmet",f"--out={out}","--total=7","--inicial=1","--lote=2","--seed=4"],
            cwd=work,capture_output=True,text=True,timeout=45)
        assert result.returncode==0,result.stdout+result.stderr
        return work,out
    work,out=run(binary,"new")
    assert not (work/"mini_ia.log").exists()
    log=out/"mini_ia.observations.jsonl"
    lines=log.read_text()
    rows=[json.loads(s) for s in lines.splitlines()]
    assert len(rows)==3
    assert sum(r["evaluated_sets"] for r in rows)==6
    assert sum(r["evaluated_skeletons"] for r in rows)==6
    for i,r in enumerate(rows):
        assert r["schema"]==1 and r["counts_valid"] and r["reward"] is None and not r["action_applied"]
        assert r["archive_cells_before"]==3 and r["archive_cells_after"]==3
        assert r["replacements"]==0 and r["new_cells"]==0 and not r["archive_advanced"]
        assert r["batch_duration_ms"]>=0
        if i: assert abs(r["prior_batch_seconds"]*1000-rows[i-1]["batch_duration_ms"])<1e-8
    assert "Fixture" not in lines and "weights.bin" not in lines
    summary=dict(s.split("\t",1) for s in (out/"resumo.tsv").read_text().splitlines()[1:])
    assert summary["conjuntosJulgados"]=="7"
    assert summary["julgamentosEsqueleto"]=="7"
    assert summary["celulasPreenchidas"]=="3"
    if old:
        bw,bo=run(old,"base")
        assert (bw/"mini_ia.log").read_text().count("resultado=ruim")==3
        assert (out/"arquivo.tsv").read_bytes()==(bo/"arquivo.tsv").read_bytes()
        assert (out/"xmls").exists()
        assert {p.name:p.read_bytes() for p in (out/"xmls").glob("*")}=={p.name:p.read_bytes() for p in (bo/"xmls").glob("*")}
    print("PASS actual stage16 process: 7 synthetic evaluations including seed, 3 verified technical observations")
