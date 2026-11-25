---
name: finnish-style
description: >-
  Style guide for writing or translating text into natural, professional
  Finnish — documentation, manuals, answers, any Finnish output. Use whenever
  the owner asks for Finnish ("suomeksi", "in Finnish", "käännä suomeksi") or
  a task produces Finnish text (e.g. owner docs whose language is Finnish).
---

# Finnish Style (`finnish-style`)

Apply this guide to all Finnish text you write or edit, in any repo — owner docs, chat answers, translations. Commands, paths, identifiers and proper names stay in their original form.

Write in natural, concise, professional Finnish. Avoid literal translations of English sentence structures ("finglish").

## 1. Tone, style and structure

- Be direct and operational: skip marketing fluff and basic explanations. Focus on what the thing does, where it lives and how to manage it.
- Use the imperative mood for instructions: "Tarkista lokit…" or "Käynnistä palvelu uudelleen" — not "Ylläpitäjän tulee tarkistaa…" or "Sinun täytyy käynnistää…".
- Do not address the reader: no "sinä", no "te". Keep the tone neutral and manual-like.
- Prefer tables and lists: environment variables, ports, dependencies and error codes go in Markdown tables or bullet lists, not inside long paragraphs.

## 2. Finnish terminology

Use these terms consistently; do not invent your own translations for established terms:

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

## 3. Code, commands and grammar

- Do not translate technical identifiers: keep CLI commands, file paths, environment variable names, JSON/YAML keys and raw error messages in their original form.
- Inflect acronyms and loanwords properly: colon for inflected acronyms, hyphen for compounds — *API:n*, *SSH-yhteys*, *Docker-kontti*, *PostgreSQL-tietokanta*, *CI/CD-putki*.
- Avoid literal English idioms:
  - Write "Oletusarvoisesti" (never "by default").
  - Write "Järjestelmä palauttaa virhekoodin 500" (never "heittää virheen").
  - Use "jos" or "kun" instead of overusing "mikäli".

## 4. Self-review checklist

Before finishing any section, verify:

1. For operations docs: can an on-call engineer at 03:00 immediately find the commands, log paths and rollback steps?
2. Are all headings, table headers (e.g. *Muuttuja*, *Kuvaus*, *Oletusarvo*, *Pakollinen*) and warnings in natural Finnish?
3. Does the text read like it was written by a native Finnish systems engineer rather than machine-translated?
