# Database Schema (Proposed)

## Tables
- recipes (id, title, description, author, source_url, servings, prep_minutes, cook_minutes, total_minutes, difficulty, rating, is_favorite, notes, cooked_count, last_cooked_at, created_at, updated_at)
- recipe_images (id, recipe_id FK, file_path, is_primary, sort_order)
- ingredients (id, recipe_id FK, raw_line, quantity_num, quantity_den, unit, name, preparation_note, sort_order)
- instructions (id, recipe_id FK, step_number, text, sort_order)
- categories (id, name)
- recipe_categories (recipe_id, category_id)
- tags (id, name)
- recipe_tags (recipe_id, tag_id)
- grocery_lists (id, name, created_at, updated_at)
- grocery_items (id, grocery_list_id FK, raw_text, quantity_num, quantity_den, unit, name, aisle_id, checked, source_recipe_ids JSON, is_pantry_hidden)
- aisles (id, name, sort_order)
- meal_plan (id, date, meal_type, recipe_id FK, servings_override)
- pantry (id, ingredient_key, quantity_info, updated_at)
- sync_meta (id, entity_type, entity_id, version, last_sync_at, deleted_at)

## Indexes
- recipes(title), recipes(updated_at)
- ingredients(recipe_id), ingredients(name)
- FTS5: recipes_fts(title, description, ingredients_text, tags_text, notes)
