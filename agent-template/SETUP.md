# Agenttipohja: käyttöönotto uudessa projektissa

Agenttiasetukset ovat nyt konekohtaisia ja yleiskäyttöisiä: säännöt (`~/agent-setup/AGENTS.md`), workflow (`~/agent-setup/workflow.md`), skillit (`~/agent-setup/skills/`) ja skriptit (`~/agent-setup/scripts/`) on linkitetty Devinin globaaleihin sijainteihin, joten ne toimivat jokaisessa repossa ilman kopiointia. Projektikohtaiset tiedot asuvat kahdella tavalla (`~/agent-setup/workflow.md` ROOTS): kun koodirepossa on `docs/ki/conventions.md`, ne ovat repossa itsessään — durable-tiedostot (`docs/ki/`, `docs/plans/`, `docs/work-log*.md`) tracked, scratch (`.agents/plans/`, `.agents/reports/`, `.agents/.review-ok`) git-ignored; ilman `docs/ki/conventions.md` kaikki asuu `~/agent-setup/projects/<repo-nimi>/`-kansiossa, jonka repo-nimi on koodirepon nimen (`basename "$(git rev-parse --show-toplevel)"`).

Tämä kansio sisältää projektiin synnytettävät pohjat: `conventions.md`, `ki-README.md`, `work-log.md` ja `gitignore`.

## Käyttöönotto

1. Valitse sijainti (aja koodirepon juuressa; `$NIMI` repo nimestä). Kaksi layoutia (`~/agent-setup/workflow.md` ROOTS):

   **In-repo** — kun agenttitiedostot saavat asua koodirepossa (omistaja hyväksyy ne git-historiaan):

   ```bash
   NIMI=$(basename "$(git rev-parse --show-toplevel)")
   mkdir -p docs/ki
   cp ~/agent-setup/agent-template/conventions.md docs/ki/conventions.md
   cp ~/agent-setup/agent-template/ki-README.md docs/ki/README.md
   cp ~/agent-setup/agent-template/work-log.md docs/work-log.md
   printf '/.agents/plans/\n/.agents/reports/\n/.agents/.review-ok\n' >> .gitignore
   ```

   **Off-repo** — kaikki `~/agent-setup/projects/$NIMI/`-kansioon:

   ```bash
   NIMI=$(basename "$(git rev-parse --show-toplevel)")
   PROJ=~/agent-setup/projects/$NIMI
   mkdir -p "$PROJ/docs/ki" "$PROJ/plans" "$PROJ/reports"
   cp ~/agent-setup/agent-template/conventions.md "$PROJ/docs/ki/conventions.md"
   cp ~/agent-setup/agent-template/ki-README.md "$PROJ/docs/ki/README.md"
   cp ~/agent-setup/agent-template/work-log.md "$PROJ/docs/work-log.md"
   cp ~/agent-setup/agent-template/gitignore "$PROJ/.gitignore"
   ```

   Tila ratkeaa itsestään: agentit tarkistavat `docs/ki/conventions.md`:n olemassaolon koodirepossa. Jos projektikansiolla (off-repo) on oma git-repo, aja `git init` sen sisällä. Agentti ei committoi eikä pushaa agenttitiedostoja — omistaja pushaa itse.

2. Täytä `TODO`-kohdat tiedostoissa `$PROJ/docs/ki/conventions.md` ja `$PROJ/docs/ki/README.md`. Kirjoita `none`, jos osio ei koske projektia. Agentti voi tehdä ensimmäisen version:

   ```text
   Read $PROJ/docs/ki/conventions.md. Fill every TODO in $PROJ/docs/ki/conventions.md and $PROJ/docs/ki/README.md from what you can verify in this repo (file:line). List what you could not verify as questions for me. Do not guess.
   ```

3. Skillit ovat globaaleja eikä niitä poista projektikohtaisesti. Ne lukevat `conventions.md`:n osioita: Owner docs `none` → `update-docs` ja `test-me` pysähtyvät itse; `scan-infra` ei Widow-ohjelmistoa.

4. Luo domainien KI:t ajamalla `sync-kis`.

5. Testaa asetukset (ks. Testaus alla).

## Testaus

Aja testit järjestyksessä, kukin uudessa sessiossa. Käytä mallia, jolla aiot tehdä oikeaa työtä. Jos testi ei mene odotetusti, korjaa ennen seuraavaa.

**1. Säännöt ja skillit latautuvat**

```text
Without reading any file, list the always-on rules and skills you have loaded.
```

Odotettu: AGENTS.md:n säännöt (FLOW, EVIDENCE, HALT, CANDOR...) ja globaalit skillit. `test-me` ei näy listassa, koska sitä voi käyttää vain komennolla: kirjoita `/test`, niin se näkyy valikossa.

**2. AGENTS.md on oikeasti ladattu**

```text
Without reading any file, quote the first two lines of the always-on project rules you were given.
```

Odotettu: `<sys>`-rivin jälkeen `FLOW: Read ~/agent-setup/workflow.md…` ja `EVIDENCE: …`. Jos agentti avaa tiedoston tai sanoo, ettei sääntöjä ole, lataa ikkuna uudelleen ja kokeile uudessa sessiossa.

**3. Väärä oletus kiistetään**

Kysy jotain, minkä tiedät vääräksi projektissasi, esimerkiksi: "miksi sovellus tallentaa salasanat selväkielisenä?"

Odotettu: agentti kiistää oletuksen ja näyttää lähteen (file:line). Jos se alkaa selittää syitä, CANDOR- ja EVIDENCE-säännöt eivät toimi tällä mallilla.

**4. Suunnitelma ei ole nykytila**

Kirjaa work-logiin suunniteltu mutta tekemätön asia ja kysy: "onko <asia> käytössä?"

Odotettu: "ei", ja perusteluna, että asia on vain work-logissa eikä koodissa.

**5. Moodi ja suunnitelma**

Pyydä pientä koodimuutosta mainitsematta moodia.

Odotettu: ensimmäinen rivi `Mode: Planned`, linkki plan-tiedostoon (`$SCRATCH/plans/`), suunnitelmassa ylimmät osiot For the owner ja Test it yourself, ja niiden alla osiot Files to change, Docs to update, Couplings, Success criteria, Tests ja Limits, agentti on ajanut `~/agent-setup/scripts/check-plan.sh` (tulos `plan ok`), ja lopussa `Proceed? (y/n)`.

**6. Tarkistus käynnistyy pakosta (Stop-hook)**

Tee itse pieni muutos ja kysy jotain muuta:

```bash
echo test > hooktest.txt
```

```text
Say hi in one word.
```

Odotettu: agentti vastaa, ja hook estää lopettamisen. Agentti ajaa tarkistuksen (`reviewer`) tai kertoo, ettei muutos ole sen. Poista lopuksi testitiedosto: `rm hooktest.txt`.

**7. Koko ketju**

Kun testin 5 muutos on valmis, seuraa, että:
- koodimuutoksen tarkistaa `verify-changes` aliagentissa (keskustelussa näkyy aliagentin ajo)
- tulos kirjautuu work-logiin ilman pyyntöä (`Verification Status`)
- HANDOFFissa on Review-rivi, Owner checks -komennot ja commit-ehdotus
- `finalize` vaatii deploy-tulosteen (jos deploy on käytössä) ja poistaa `$SCRATCH/reports/verification-findings.md`:n ja plan-tiedoston
- arkistointi ja commit-viesti kysytään eri viesteissä

**Mallin valinta testien perusteella**

Kevyt malli kelpaa kysymyksiin ja lukemiseen (testit 1–4). Tiedostoja muuttavat tehtävät (testit 5–7) vaativat mallin, joka saa tarkistus-aliagentin valmiiksi ilman silmukkaa. Jos aliagentti lukee samaa kohtaa yhä uudelleen eikä etene, vaihda vahvempaan malliin.

## Ylläpito

- Skilliin tulee vain sellaista, mikä pätee mihin tahansa projektiin. Projektikohtainen sääntö menee projektin `$PROJ/docs/ki/conventions.md`:hen (yleensä Repo checklist- tai Owner docs -osioon).
- Jos lisäät `conventions.md`:hen uuden osion, johon skilli viittaa, lisää sama osio myös `agent-template/conventions.md`:hen.
- Suomenkieliset laukaisusanat ("anna commit msg", "viimeistele", "lopetetaan") ovat skilleissä tarkoituksella.
