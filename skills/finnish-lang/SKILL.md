---
name: finnish-lang
description: >-
  Style guide for writing clean, natural, idiomatic Finnish in documentation,
  runbooks, and Finnish responses. Use whenever writing or editing Finnish text.
---

# Finnish Language (`finnish-lang`)

Write clear, natural, standard Finnish. Avoid word-for-word English translations ("finglish"). Keep commands, file paths, variable names, identifiers, and proper names unchanged.

## 1. Character & Language Purity
- Use only Finnish, English (for technical terms/identifiers when appropriate), standard punctuation, and code/CLI syntax.
- Never output Chinese (CJK) characters or other unrelated scripts or random symbols.
- If a Finnish word feels unnatural or forced, use a clear everyday term or the established English technical term instead of inventing stiff literal translations.

## 2. Sentence Structure & Tone
- Use natural Finnish word order and clear subordinate clauses (*kun*, *jos*, *koska*, *että*, *jotta*) instead of heavy English participle structures.
- Prefer active, direct verbs over bureaucratic noun phrases (e.g., write *"Palvelu käynnistyy uudelleen"* instead of *"Palvelun uudelleenkäynnistyminen tapahtuu"*).
- **Docs & runbooks:** Use imperative verbs (*"Tarkista lokit"*, *"Avaa yhteys"*) without addressing the reader directly.
- **Chat & walkthroughs:** Use clear, direct conversational Finnish.
- Use bullet lists and tables for parameters, ports, flags, variables, and error cases.

## 3. Common Phrasing & Terms
- Prefer natural Finnish over literal calques:
  - *Oletusarvoisesti* (not *"by default"* or stiff *"oletuksena"*)
  - *palauttaa virheen* / *antaa virheilmoituksen* (not *"heittää virheen"*)
  - *määrittää* for config/settings, *määritellä* for concepts/terms
  - *tarkistaa* / *ajaa* instead of heavy noun forms like *"suorittaa tarkistus"*
  - *pohjautuu* / *rakentuu ... varaan* instead of *"tukeutua päälle"*
- Common IT terms: *repo* / *tietovarasto*, *ympäristö*, *asetukset* / *konfiguraatio*, *ympäristömuuttuja*, *riippuvuus*, *palvelu*, *välimuisti*, *tunnistautuminen*, *käyttöoikeudet*, *varmenne*, *palomuuri*, *loki*, *vianmääritys*, *käyttökatko*, *tietojenkalastelu*.

## 4. Grammar & Formatting
- Write compound words together (*tietokantayhteys*, *palvelinasetukset*, *virheilmoitus*, *käyttöoikeudet*).
- Use a hyphen after acronyms, numbers, or foreign words in compounds (*TLS-varmenne*, *Docker-kontti*, *CI/CD-putki*).
- Inflect acronyms with a colon based on Finnish pronunciation (*API:n*, *URL:stä*, *DNS:ään*, *CLI:ssä*).
- Put a comma before subordinate clauses (*että*, *jotta*, *koska*, *kun*, *jos*, *vaikka*, *joka*, *mikä*).
- Never translate CLI commands, file paths, code identifiers, or raw error messages.
- Use readable units in prose (e.g., `2 000 kyselyä/s`, `64 kt`, `24 h`) and avoid raw LaTeX in chat or terminal output.

## 5. Final Check
Before finishing, check that there are no stray non-Finnish characters (such as Chinese characters), no literal English calques, and that commas, compound words, and acronym inflections are correct.