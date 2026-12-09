---
name: finnish-lang
description: >-
  Style guide for writing natural, idiomatic, professional Finnish —
  operations manuals, documentation, and answers. Use whenever writing or
  editing Finnish text.
---

# Finnish Language (`finnish-lang`)

Apply this guide to all Finnish text you write or edit. Keep commands, file paths, identifiers, and proper names in their original form.

Write natural, concise, idiomatic Finnish. Never translate English sentence structures word-for-word ("finglish"). Think of the facts first and express them directly in standard Finnish prose.

## 1. Sentence structure and Finnish phrasing

- **Keep word order natural:** Place the subject and finite verb naturally; avoid stacked English-style participle clauses (*lauseenvastikkeet* like "asetuksen ollessa päällä…"). Use clear subordinate clauses instead (*"Kun asetus on päällä…"*).
- **Avoid unnecessary passive and bureaucratic filler:**
  - Write *"Palvelu käynnistyy uudelleen"* — not *"Palvelun uudelleenkäynnistyminen tapahtuu"*.
  - Write *"Lisää rivi tiedostoon"* — not *"Rivin lisääminen tiedostoon tulee suorittaa"*.
- **Tone by context (Docs vs. Chat):**
  - **Documentation & runbooks:** Use the imperative mood (*"Tarkista lokit"*, *"Avaa yhteys"*) and do not address the reader (*sinä*, *te*).
  - **Chat explanations & walkthroughs:** Use a clear, direct conversational tone; addressing the owner directly (*sinä*) is natural and preferred.
- **Prefer tables and bullet lists:** Put environment variables, ports, flags, dependencies, and error codes into Markdown tables or bullet lists instead of dense paragraphs.

## 2. Avoid literal English idioms (calques)

| Avoid (Finglish / AI-ism) | Use natural Finnish |
|---|---|
| *by default* / *oletuksena* | *Oletusarvoisesti* |
| *heittää virheen* | *palauttaa virheen* / *antaa virheilmoituksen* |
| *määritellä* (kun tarkoitetaan *configure*) | *määrittää* (asetukset määritetään, käsitteet määritellään) |
| *validoida / validaatio* | *tarkistaa / tarkistus* |
| *parsia* | *jäsentää* (tai *parsia* epävirallisissa muistiinpanoissa) |
| *suorittaa tarkistus / ajo* | *tarkistaa / ajaa* (suora verbi substantiivitaudin sijaan) |
| *tukeutua / perustua päälle* (*built on top of*) | *pohjautuu* / *rakentuu … varaan* |
| *ottaa huomioon että* (turhana täytteenä) | suora väite ilman johdantoa |
| *mikäli* (ylikäytettynä) | *jos* / *kun* |
| *riippuen siitä* (*depending on*) | *sen mukaan, …* |
| *varmista että* (ilman pilkkua) | *Varmista, että …* (muista pilkku sivulauseen eteen) |

## 3. Finnish terminology

Use established Finnish IT and systems terminology consistently:

| English | Finnish |
|---|---|
| repository | tietovarasto (or *repo*) |
| deployment | käyttöönotto / julkaisu |
| environment | ympäristö (*tuotantoympäristö*, *testiympäristö*) |
| configuration / config | asetukset / konfiguraatio |
| environment variable | ympäristömuuttuja |
| dependency | riippuvuus |
| service / daemon | palvelu / taustaprosessi |
| container / image | kontti / levykuva (or *Docker-image*) |
| cluster / node | klusteri / solmu |
| load balancer | kuormantasain |
| reverse proxy | käänteinen välityspalvelin |
| database / migration | tietokanta / tietokantamigraatio |
| backup / restore | varmuuskopio / palautus |
| cache | välimuisti |
| endpoint | rajapintapiste / päätepiste |
| authentication / authorization | tunnistautuminen / valtuutus (käyttöoikeudet) |
| secret / token / key | salaisuus (or *secret*) / tunniste (*token*) / avain |
| certificate | varmenne (*TLS-varmenne*) |
| firewall | palomuuri |
| log / logging | loki / lokitus |
| monitoring / alerting | valvonta / hälytykset |
| troubleshooting | vianmääritys / vianetsintä |
| downtime / maintenance window | käyttökatko / huoltoikkuna |
| rollback | palautus edelliseen versioon (or *rollback*) |
| account / account ID | tili / tilitunniste |
| debug / debug log | virheenkorjaus- / virheenkorjausloki |
| backend | taustapalvelu |
| workspace | työtila |
| phishing | tietojenkalastelu |

## 4. Grammar, punctuation, and compounds

- **Compound words (*yhdyssanat*):** Write compounds together (*tietokantayhteys*, *palvelinasetukset*, *virheilmoitus*, *käyttöoikeudet*, *datamuutos*, *datatiedosto*, *virheenkorjaustila*). Use a hyphen when the first part is an acronym, number, or foreign word (*SSH-yhteys*, *TLS-varmenne*, *Docker-kontti*, *PostgreSQL-tietokanta*, *CI/CD-putki*, *kernel-loki*).
- **Inflecting acronyms:** Attach case endings with a colon — *API:n*, *URL:stä*, *DNS:ään*, *CLI:ssä* (read the pronunciation aloud to pick the right vowel: *ä* vs. *a*).
- **Comma rules:** Always place a comma before subordinate clauses (*että*, *jotta*, *koska*, *kun*, *jos*, *vaikka*, *joka*, *mikä*) and between coordinated clauses or items when needed for clarity.
- **Keep technical tokens untouched:** Never translate CLI commands, file paths, variable names, YAML/JSON keys, or raw error strings.
- **Numbers and units:** Write numbers and units in plain, readable Finnish (e.g., `2 000 kyselyä/s`, `64 kt`, `24 h`). Avoid raw LaTeX math notation in chat or terminal output.

## 5. Self-review checklist

Before finishing any Finnish text, verify:

1. Are all sentences free of English word order and literal calques?
2. Are compound words, hyphens, colons in acronyms, and commas before subordinate clauses correct?
3. Are all headings and table headers (e.g. *Muuttuja*, *Kuvaus*, *Oletusarvo*, *Pakollinen*) in idiomatic Finnish?
4. Does the text read as if written directly by a native Finnish systems engineer?
5. Are technical terms like *tili*, *virheenkorjaus-*, *taustapalvelu*, and *tietojenkalastelu* used consistently?
