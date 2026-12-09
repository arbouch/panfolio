# Adding a New Import Parser

1. Create parser class implementing RecipeParser interface in lib/data/parsers/
2. Implement canParse(url, html) and parse(url, html) returning ParsedRecipe
3. Register in ParserRegistry
4. Add tests with fixtures in 	est/fixtures/parsers/
5. Update docs
