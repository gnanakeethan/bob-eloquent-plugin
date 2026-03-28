{{- if .Tables -}}
{{$.Importer.Import "context"}}
{{$.Importer.Import "database/sql"}}
{{$.Importer.Import "errors"}}
{{$.Importer.Import "fmt"}}
{{$.Importer.Import "github.com/stephenafamo/bob"}}
{{$.Importer.Import (printf "github.com/stephenafamo/bob/dialect/%s" $.Dialect)}}
{{$.Importer.Import (printf "github.com/stephenafamo/bob/dialect/%s/dialect" $.Dialect)}}
{{$.Importer.Import (printf "github.com/stephenafamo/bob/dialect/%s/sm" $.Dialect)}}
{{$.Importer.Import (printf "github.com/stephenafamo/bob/dialect/%s/um" $.Dialect)}}
{{$.Importer.Import (printf "github.com/stephenafamo/bob/dialect/%s/dm" $.Dialect)}}

// Eloquent-style helper methods for all tables
{{- range $table := .Tables }}
{{- $tAlias := $.Aliases.Table $table.Key -}}
{{- $modelName := $tAlias.UpSingular -}}
{{- $tableName := $table.Name -}}
{{- $pkConstraint := $table.Constraints.Primary -}}
{{- $isView := not $pkConstraint -}}

// {{ $modelName }}Eloquent provides Laravel Eloquent-style helper methods
type {{ $modelName }}Eloquent struct{}

// {{ $modelName }}EloquentHelper instance
var {{ $modelName }}EloquentHelper = {{ $modelName }}Eloquent{}

// ============================================================================
// RETRIEVING MODELS
// ============================================================================

// All retrieves all {{ $tAlias.UpPlural }} from the database
func (e {{ $modelName }}Eloquent) All(ctx context.Context, exec bob.Executor) ({{ $modelName }}Slice, error) {
	return {{ $tAlias.UpPlural }}.Query().All(ctx, exec)
}

{{- if $pkConstraint }}
{{- range $i, $colName := $pkConstraint.Columns }}
{{- $col := $table.GetColumn $colName }}
{{- $colAlias := $tAlias.Column $colName }}

// Find{{ $colAlias }} retrieves a single {{ $modelName }} by {{ $colName }}, returns nil if not found
func (e {{ $modelName }}Eloquent) Find{{ $colAlias }}(ctx context.Context, exec bob.Executor, {{ camelCase $colName }} {{ $.Types.Get $.CurrentPackage $.Importer $col.Type }}) (*{{ $modelName }}, error) {
	result, err := {{ $tAlias.UpPlural }}.Query(
		sm.Where({{ $tAlias.UpPlural }}.Columns.{{ $colAlias }}.EQ({{$.Dialect}}.Arg({{ camelCase $colName }}))),
	).One(ctx, exec)
	if err != nil {
		if errors.Is(err, sql.ErrNoRows) {
			return nil, nil
		}
		return nil, fmt.Errorf("error finding {{ $modelName }}: %w", err)
	}
	return result, nil
}

// FindOrFail{{ $colAlias }} retrieves a single {{ $modelName }} by {{ $colName }} or returns an error if not found
func (e {{ $modelName }}Eloquent) FindOrFail{{ $colAlias }}(ctx context.Context, exec bob.Executor, {{ camelCase $colName }} {{ $.Types.Get $.CurrentPackage $.Importer $col.Type }}) (*{{ $modelName }}, error) {
	result, err := {{ $tAlias.UpPlural }}.Query(
		sm.Where({{ $tAlias.UpPlural }}.Columns.{{ $colAlias }}.EQ({{$.Dialect}}.Arg({{ camelCase $colName }}))),
	).One(ctx, exec)
	if err != nil {
		if errors.Is(err, sql.ErrNoRows) {
			return nil, fmt.Errorf("{{ $modelName }} not found with {{ $colName }}=%v", {{ camelCase $colName }})
		}
		return nil, fmt.Errorf("error finding {{ $modelName }}: %w", err)
	}
	return result, nil
}

// FindOr{{ $colAlias }} retrieves a single {{ $modelName }} by {{ $colName }} or executes callback if not found
func (e {{ $modelName }}Eloquent) FindOr{{ $colAlias }}(ctx context.Context, exec bob.Executor, {{ camelCase $colName }} {{ $.Types.Get $.CurrentPackage $.Importer $col.Type }}, orFunc func() (*{{ $modelName }}, error)) (*{{ $modelName }}, error) {
	result, err := e.Find{{ $colAlias }}(ctx, exec, {{ camelCase $colName }})
	if err != nil {
		return nil, err
	}
	if result == nil {
		return orFunc()
	}
	return result, nil
}
{{- end }}

// FindMany retrieves multiple {{ $tAlias.UpPlural }} by primary key values
func (e {{ $modelName }}Eloquent) FindMany(ctx context.Context, exec bob.Executor, ids []{{ $.Types.Get $.CurrentPackage $.Importer ($table.GetColumn (index $pkConstraint.Columns 0)).Type }}) ({{ $modelName }}Slice, error) {
	{{- $firstPKCol := index $pkConstraint.Columns 0 }}
	{{- $pkColAlias := $tAlias.Column $firstPKCol }}
	if len(ids) == 0 {
		return {{ $modelName }}Slice{}, nil
	}

	args := make([]bob.Expression, len(ids))
	for i, id := range ids {
		args[i] = {{$.Dialect}}.Arg(id)
	}

	return {{ $tAlias.UpPlural }}.Query(
		sm.Where({{ $tAlias.UpPlural }}.Columns.{{ $pkColAlias }}.In(args...)),
	).All(ctx, exec)
}
{{- end }}

// First retrieves the first {{ $modelName }} matching the query, returns nil if not found
func (e {{ $modelName }}Eloquent) First(ctx context.Context, exec bob.Executor, queryMods ...bob.Mod[*dialect.SelectQuery]) (*{{ $modelName }}, error) {
	result, err := {{ $tAlias.UpPlural }}.Query(queryMods...).One(ctx, exec)
	if err != nil {
		if errors.Is(err, sql.ErrNoRows) {
			return nil, nil
		}
		return nil, fmt.Errorf("error executing query: %w", err)
	}
	return result, nil
}

// FirstOrFail retrieves the first {{ $modelName }} matching the query or returns an error if not found
func (e {{ $modelName }}Eloquent) FirstOrFail(ctx context.Context, exec bob.Executor, queryMods ...bob.Mod[*dialect.SelectQuery]) (*{{ $modelName }}, error) {
	result, err := {{ $tAlias.UpPlural }}.Query(queryMods...).One(ctx, exec)
	if err != nil {
		if errors.Is(err, sql.ErrNoRows) {
			return nil, errors.New("no {{ $modelName }} found matching query")
		}
		return nil, fmt.Errorf("error executing query: %w", err)
	}
	return result, nil
}

// FirstOr retrieves the first {{ $modelName }} matching the query or executes callback if not found
func (e {{ $modelName }}Eloquent) FirstOr(ctx context.Context, exec bob.Executor, orFunc func() (*{{ $modelName }}, error), queryMods ...bob.Mod[*dialect.SelectQuery]) (*{{ $modelName }}, error) {
	result, err := e.First(ctx, exec, queryMods...)
	if err != nil {
		return nil, err
	}
	if result == nil {
		return orFunc()
	}
	return result, nil
}

// FirstWhere is a shorthand for Where + First
func (e {{ $modelName }}Eloquent) FirstWhere(ctx context.Context, exec bob.Executor, expr bob.Expression) (*{{ $modelName }}, error) {
	return e.First(ctx, exec, sm.Where(expr))
}

// Get retrieves all {{ $tAlias.UpPlural }} matching the query
func (e {{ $modelName }}Eloquent) Get(ctx context.Context, exec bob.Executor, queryMods ...bob.Mod[*dialect.SelectQuery]) ({{ $modelName }}Slice, error) {
	return {{ $tAlias.UpPlural }}.Query(queryMods...).All(ctx, exec)
}

{{- if not $isView }}
// FirstOrCreate retrieves the first {{ $modelName }} matching the query or creates a new one with the given setter
func (e {{ $modelName }}Eloquent) FirstOrCreate(ctx context.Context, exec bob.Executor, setter *{{ $modelName }}Setter, queryMods ...bob.Mod[*dialect.SelectQuery]) (*{{ $modelName }}, bool, error) {
	result, err := {{ $tAlias.UpPlural }}.Query(queryMods...).One(ctx, exec)
	if err == nil {
		return result, false, nil
	}

	if errors.Is(err, sql.ErrNoRows) {
		newRecord, createErr := {{ $tAlias.UpPlural }}.Insert(setter).One(ctx, exec)
		if createErr != nil {
			return nil, false, fmt.Errorf("error creating {{ $modelName }}: %w", createErr)
		}
		return newRecord, true, nil
	}

	return nil, false, fmt.Errorf("error executing query: %w", err)
}

// FirstOrNew retrieves the first {{ $modelName }} matching the query or returns a new instance with the given setter applied
func (e {{ $modelName }}Eloquent) FirstOrNew(ctx context.Context, exec bob.Executor, setter *{{ $modelName }}Setter, queryMods ...bob.Mod[*dialect.SelectQuery]) (*{{ $modelName }}, bool, error) {
	result, err := {{ $tAlias.UpPlural }}.Query(queryMods...).One(ctx, exec)
	if err == nil {
		return result, false, nil
	}

	if errors.Is(err, sql.ErrNoRows) {
		newInstance := &{{ $modelName }}{}
		setter.Overwrite(newInstance)
		return newInstance, true, nil
	}

	return nil, false, fmt.Errorf("error executing query: %w", err)
}

// UpdateOrCreate updates the first {{ $modelName }} matching the query or creates a new one
func (e {{ $modelName }}Eloquent) UpdateOrCreate(ctx context.Context, exec bob.Executor, setter *{{ $modelName }}Setter, queryMods ...bob.Mod[*dialect.SelectQuery]) (*{{ $modelName }}, bool, error) {
	existing, err := {{ $tAlias.UpPlural }}.Query(queryMods...).One(ctx, exec)
	if err == nil {
		{{- if $pkConstraint }}
		{{- $firstPKCol := index $pkConstraint.Columns 0 }}
		{{- $pkColAlias := $tAlias.Column $firstPKCol }}
		updated, updateErr := {{ $tAlias.UpPlural }}.Update(setter.UpdateMod(), um.Where({{ $tAlias.UpPlural }}.Columns.{{ $pkColAlias }}.EQ({{$.Dialect}}.Arg(existing.{{ $pkColAlias }})))).One(ctx, exec)
		{{- else }}
		return nil, false, fmt.Errorf("cannot update {{ $modelName }}: no primary key defined")
		{{- end }}
		if updateErr != nil {
			return nil, false, fmt.Errorf("error updating {{ $modelName }}: %w", updateErr)
		}
		return updated, false, nil
	}

	if errors.Is(err, sql.ErrNoRows) {
		created, createErr := {{ $tAlias.UpPlural }}.Insert(setter).One(ctx, exec)
		if createErr != nil {
			return nil, false, fmt.Errorf("error creating {{ $modelName }}: %w", createErr)
		}
		return created, true, nil
	}

	return nil, false, fmt.Errorf("error executing query: %w", err)
}
{{- end }}

// Chunk processes {{ $tAlias.UpPlural }} in batches
func (e {{ $modelName }}Eloquent) Chunk(ctx context.Context, exec bob.Executor, size int, callback func({{ $modelName }}Slice) error, queryMods ...bob.Mod[*dialect.SelectQuery]) error {
	offset := 0
	for {
		mods := append(queryMods, sm.Limit(int64(size)), sm.Offset(int64(offset)))
		chunk, err := {{ $tAlias.UpPlural }}.Query(mods...).All(ctx, exec)
		if err != nil {
			return fmt.Errorf("error fetching chunk: %w", err)
		}

		if len(chunk) == 0 {
			break
		}

		if err := callback(chunk); err != nil {
			return err
		}

		if len(chunk) < size {
			break
		}

		offset += size
	}
	return nil
}

{{- if $pkConstraint }}
{{- $firstPKCol := index $pkConstraint.Columns 0 }}
{{- $pkColAlias := $tAlias.Column $firstPKCol }}

// ChunkById processes {{ $tAlias.UpPlural }} in batches using ID-based pagination
func (e {{ $modelName }}Eloquent) ChunkById(ctx context.Context, exec bob.Executor, size int, callback func({{ $modelName }}Slice) error, queryMods ...bob.Mod[*dialect.SelectQuery]) error {
	var lastID {{ $.Types.Get $.CurrentPackage $.Importer ($table.GetColumn $firstPKCol).Type }}

	for {
		mods := append([]bob.Mod[*dialect.SelectQuery]{
			sm.Where({{ $tAlias.UpPlural }}.Columns.{{ $pkColAlias }}.GT({{$.Dialect}}.Arg(lastID))),
			sm.OrderBy({{ $tAlias.UpPlural }}.Columns.{{ $pkColAlias }}).Asc(),
			sm.Limit(int64(size)),
		}, queryMods...)

		chunk, err := {{ $tAlias.UpPlural }}.Query(mods...).All(ctx, exec)
		if err != nil {
			return fmt.Errorf("error fetching chunk: %w", err)
		}

		if len(chunk) == 0 {
			break
		}

		if err := callback(chunk); err != nil {
			return err
		}

		lastID = chunk[len(chunk)-1].{{ $pkColAlias }}

		if len(chunk) < size {
			break
		}
	}
	return nil
}
{{- end }}


// Pluck retrieves a slice of values for a single column
func (e {{ $modelName }}Eloquent) Pluck(ctx context.Context, exec bob.Executor, column string, queryMods ...bob.Mod[*dialect.SelectQuery]) ([]interface{}, error) {
	mods := append([]bob.Mod[*dialect.SelectQuery]{
		sm.From({{ $tAlias.UpPlural }}.Name()),
		sm.Columns({{$.Dialect}}.Quote(column)),
	}, queryMods...)

	queryS, args, err := {{$.Dialect}}.Select(mods...).Build(ctx)
	if err != nil {
		return nil, fmt.Errorf("error building query: %w", err)
	}

	rows, err := exec.QueryContext(ctx, queryS, args...)
	if err != nil {
		return nil, fmt.Errorf("error executing pluck query: %w", err)
	}
	defer rows.Close()

	var values []interface{}
	for rows.Next() {
		var value interface{}
		if err := rows.Scan(&value); err != nil {
			return nil, fmt.Errorf("error scanning value: %w", err)
		}
		values = append(values, value)
	}

	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("error iterating rows: %w", err)
	}

	return values, nil
}

// ============================================================================
// AGGREGATES
// ============================================================================

// Count counts all {{ $tAlias.UpPlural }}
func (e {{ $modelName }}Eloquent) Count(ctx context.Context, exec bob.Executor, queryMods ...bob.Mod[*dialect.SelectQuery]) (int64, error) {
	countMods := append([]bob.Mod[*dialect.SelectQuery]{
		sm.From({{ $tAlias.UpPlural }}.Name()),
		sm.Columns({{$.Dialect}}.F("COUNT", "*")),
	}, queryMods...)

	queryS, args, err := {{$.Dialect}}.Select(countMods...).Build(ctx)
	if err != nil {
		return 0, fmt.Errorf("error building count query: %w", err)
	}

	var count int64
	rows, err := exec.QueryContext(ctx, queryS, args...)
	if err != nil {
		return 0, fmt.Errorf("error counting {{ $tAlias.UpPlural }}: %w", err)
	}

	err = rows.Scan(&count)

	return count, err
}

// CountWhere is an alias for Count (for backward compatibility)
func (e {{ $modelName }}Eloquent) CountWhere(ctx context.Context, exec bob.Executor, queryMods ...bob.Mod[*dialect.SelectQuery]) (int64, error) {
	return e.Count(ctx, exec, queryMods...)
}

// Max returns the maximum value of a column
func (e {{ $modelName }}Eloquent) Max(ctx context.Context, exec bob.Executor, column string, queryMods ...bob.Mod[*dialect.SelectQuery]) (interface{}, error) {
	mods := append([]bob.Mod[*dialect.SelectQuery]{
		sm.From({{ $tAlias.UpPlural }}.Name()),
		sm.Columns({{$.Dialect}}.F("MAX", {{$.Dialect}}.Quote(column))),
	}, queryMods...)

	queryS, args, err := {{$.Dialect}}.Select(mods...).Build(ctx)
	if err != nil {
		return nil, fmt.Errorf("error building query: %w", err)
	}

	var max interface{}
	rows, err := exec.QueryContext(ctx, queryS, args...)
	if err != nil {
		if errors.Is(err, sql.ErrNoRows) {
			return nil, nil
		}
		return nil, fmt.Errorf("error getting max: %w", err)
	}
	err = rows.Scan(&max)

	return max, err
}

// Min returns the minimum value of a column
func (e {{ $modelName }}Eloquent) Min(ctx context.Context, exec bob.Executor, column string, queryMods ...bob.Mod[*dialect.SelectQuery]) (interface{}, error) {
	mods := append([]bob.Mod[*dialect.SelectQuery]{
		sm.From({{ $tAlias.UpPlural }}.Name()),
		sm.Columns({{$.Dialect}}.F("MIN", {{$.Dialect}}.Quote(column))),
	}, queryMods...)

	queryS, args, err := {{$.Dialect}}.Select(mods...).Build(ctx)
	if err != nil {
		return nil, fmt.Errorf("error building query: %w", err)
	}

	var min interface{}
	rows, err := exec.QueryContext(ctx, queryS, args...)
	if err != nil {
		if errors.Is(err, sql.ErrNoRows) {
			return nil, nil
		}
		return nil, fmt.Errorf("error getting min: %w", err)
	}
  err = rows.Scan(&min)

	return min, err
}

// Avg returns the average value of a column
func (e {{ $modelName }}Eloquent) Avg(ctx context.Context, exec bob.Executor, column string, queryMods ...bob.Mod[*dialect.SelectQuery]) (float64, error) {
	mods := append([]bob.Mod[*dialect.SelectQuery]{
		sm.From({{ $tAlias.UpPlural }}.Name()),
		sm.Columns({{$.Dialect}}.F("AVG", {{$.Dialect}}.Quote(column))),
	}, queryMods...)

	queryS, args, err := {{$.Dialect}}.Select(mods...).Build(ctx)
	if err != nil {
		return 0, fmt.Errorf("error building query: %w", err)
	}

	var avg sql.NullFloat64
	rows, err := exec.QueryContext(ctx, queryS, args...)
	if err != nil {
		return 0, fmt.Errorf("error getting avg: %w", err)
	}

	err = rows.Scan(&avg)

	if !avg.Valid {
		return 0, nil
	}

	return avg.Float64, err
}

// Sum returns the sum of a column
func (e {{ $modelName }}Eloquent) Sum(ctx context.Context, exec bob.Executor, column string, queryMods ...bob.Mod[*dialect.SelectQuery]) (float64, error) {
	mods := append([]bob.Mod[*dialect.SelectQuery]{
		sm.From({{ $tAlias.UpPlural }}.Name()),
		sm.Columns({{$.Dialect}}.F("SUM", {{$.Dialect}}.Quote(column))),
	}, queryMods...)

	queryS, args, err := {{$.Dialect}}.Select(mods...).Build(ctx)
	if err != nil {
		return 0, fmt.Errorf("error building query: %w", err)
	}

	var sum sql.NullFloat64
	rows, err := exec.QueryContext(ctx, queryS, args...)
	if err != nil {
		return 0, fmt.Errorf("error getting sum: %w", err)
	}

  err = rows.Scan(&sum)
	if !sum.Valid {
		return 0, nil
	}

	return sum.Float64, err
}


{{- if not $isView }}

// ============================================================================
// INSERTING AND UPDATING
// ============================================================================

// Create inserts a new {{ $modelName }} using the provided setter
func (e {{ $modelName }}Eloquent) Create(ctx context.Context, exec bob.Executor, setter *{{ $modelName }}Setter) (*{{ $modelName }}, error) {
	return {{ $tAlias.UpPlural }}.Insert(setter).One(ctx, exec)
}

// UpdateQuery performs a mass update on {{ $tAlias.UpPlural }} matching the query
func (e {{ $modelName }}Eloquent) UpdateQuery(ctx context.Context, exec bob.Executor, setter *{{ $modelName }}Setter, queryMods ...bob.Mod[*dialect.UpdateQuery]) (int64, error) {
	mods := append([]bob.Mod[*dialect.UpdateQuery]{setter.UpdateMod()}, queryMods...)
	result, err := {{ $tAlias.UpPlural }}.Update(mods...).Exec(ctx, exec)
	if err != nil {
		return 0, fmt.Errorf("error updating {{ $tAlias.UpPlural }}: %w", err)
	}

	return result, nil
}

{{- if $pkConstraint }}
{{- $firstPKCol := index $pkConstraint.Columns 0 }}
{{- $col := $table.GetColumn $firstPKCol }}
{{- $pkColAlias := $tAlias.Column $firstPKCol }}

{{- end }}

// ============================================================================
// DELETING
// ============================================================================

// Delete deletes {{ $tAlias.UpPlural }} matching the query
func (e {{ $modelName }}Eloquent) Delete(ctx context.Context, exec bob.Executor, queryMods ...bob.Mod[*dialect.DeleteQuery]) (int64, error) {
	result, err := {{ $tAlias.UpPlural }}.Delete(queryMods...).Exec(ctx, exec)
	if err != nil {
		return 0, fmt.Errorf("error deleting {{ $tAlias.UpPlural }}: %w", err)
	}

	return result, nil
}

{{- if $pkConstraint }}
{{- $firstPKCol := index $pkConstraint.Columns 0 }}
{{- $pkColAlias := $tAlias.Column $firstPKCol }}

// Destroy deletes {{ $tAlias.UpPlural }} by primary key(s)
func (e {{ $modelName }}Eloquent) Destroy(ctx context.Context, exec bob.Executor, ids ...{{ $.Types.Get $.CurrentPackage $.Importer ($table.GetColumn $firstPKCol).Type }}) (int64, error) {
	if len(ids) == 0 {
		return 0, nil
	}

	args := make([]bob.Expression, len(ids))
	for i, id := range ids {
		args[i] = {{$.Dialect}}.Arg(id)
	}

	return e.Delete(ctx, exec, dm.Where({{ $tAlias.UpPlural }}.Columns.{{ $pkColAlias }}.In(args...)))
}
{{- end }}
{{- end }}

// ============================================================================
// QUERY HELPERS
// ============================================================================

// Where is a convenience method for adding WHERE conditions
func (e {{ $modelName }}Eloquent) Where(expr bob.Expression) bob.Mod[*dialect.SelectQuery] {
	return sm.Where(expr)
}


// OrderBy is a convenience method for ORDER BY clauses
func (e {{ $modelName }}Eloquent) OrderBy(column bob.Expression) bob.Mod[*dialect.SelectQuery] {
	return sm.OrderBy(column)
}

// Limit is a convenience method for LIMIT clauses
func (e {{ $modelName }}Eloquent) Limit(limit int64) bob.Mod[*dialect.SelectQuery] {
	return sm.Limit(limit)
}

// Offset is a convenience method for OFFSET clauses
func (e {{ $modelName }}Eloquent) Offset(offset int64) bob.Mod[*dialect.SelectQuery] {
	return sm.Offset(offset)
}

{{- end }}

// ============================================================================
// PACKAGE-LEVEL CONVENIENCE FUNCTIONS
// ============================================================================

{{- range $table := .Tables }}
{{- $tAlias := $.Aliases.Table $table.Key -}}
{{- $modelName := $tAlias.UpSingular -}}
{{- $pkConstraint := $table.Constraints.Primary -}}
{{- $isView := not $pkConstraint -}}

// All{{ $tAlias.UpPlural }} retrieves all {{ $tAlias.UpPlural }}
func All{{ $tAlias.UpPlural }}(ctx context.Context, exec bob.Executor) ({{ $modelName }}Slice, error) {
	return {{ $modelName }}EloquentHelper.All(ctx, exec)
}

{{- if $pkConstraint }}
{{- $firstPKCol := index $pkConstraint.Columns 0 }}
{{- $col := $table.GetColumn $firstPKCol }}
{{- $colAlias := $tAlias.Column $firstPKCol }}

// Find{{ $modelName }}OrFail finds a {{ $modelName }} by primary key or fails
func Find{{ $modelName }}OrFail(ctx context.Context, exec bob.Executor, {{ camelCase $firstPKCol }} {{ $.Types.Get $.CurrentPackage $.Importer $col.Type }}) (*{{ $modelName }}, error) {
	return {{ $modelName }}EloquentHelper.FindOrFail{{ $colAlias }}(ctx, exec, {{ camelCase $firstPKCol }})
}

// Find{{ $modelName }}Or finds a {{ $modelName }} by primary key or executes callback
func Find{{ $modelName }}Or(ctx context.Context, exec bob.Executor, {{ camelCase $firstPKCol }} {{ $.Types.Get $.CurrentPackage $.Importer $col.Type }}, orFunc func() (*{{ $modelName }}, error)) (*{{ $modelName }}, error) {
	return {{ $modelName }}EloquentHelper.FindOr{{ $colAlias }}(ctx, exec, {{ camelCase $firstPKCol }}, orFunc)
}

// FindMany{{ $tAlias.UpPlural }} finds multiple {{ $tAlias.UpPlural }} by primary keys
func FindMany{{ $tAlias.UpPlural }}(ctx context.Context, exec bob.Executor, ids []{{ $.Types.Get $.CurrentPackage $.Importer $col.Type }}) ({{ $modelName }}Slice, error) {
	return {{ $modelName }}EloquentHelper.FindMany(ctx, exec, ids)
}
{{- end }}

// First{{ $modelName }} retrieves the first {{ $modelName }}
func First{{ $modelName }}(ctx context.Context, exec bob.Executor, queryMods ...bob.Mod[*dialect.SelectQuery]) (*{{ $modelName }}, error) {
	return {{ $modelName }}EloquentHelper.First(ctx, exec, queryMods...)
}

// First{{ $modelName }}OrFail retrieves the first {{ $modelName }} or fails
func First{{ $modelName }}OrFail(ctx context.Context, exec bob.Executor, queryMods ...bob.Mod[*dialect.SelectQuery]) (*{{ $modelName }}, error) {
	return {{ $modelName }}EloquentHelper.FirstOrFail(ctx, exec, queryMods...)
}

// First{{ $modelName }}Or retrieves the first {{ $modelName }} or executes callback
func First{{ $modelName }}Or(ctx context.Context, exec bob.Executor, orFunc func() (*{{ $modelName }}, error), queryMods ...bob.Mod[*dialect.SelectQuery]) (*{{ $modelName }}, error) {
	return {{ $modelName }}EloquentHelper.FirstOr(ctx, exec, orFunc, queryMods...)
}

// First{{ $modelName }}Where is a shorthand for Where + First
func First{{ $modelName }}Where(ctx context.Context, exec bob.Executor, expr bob.Expression) (*{{ $modelName }}, error) {
	return {{ $modelName }}EloquentHelper.FirstWhere(ctx, exec, expr)
}

// Get{{ $tAlias.UpPlural }} retrieves {{ $tAlias.UpPlural }} matching the query
func Get{{ $tAlias.UpPlural }}(ctx context.Context, exec bob.Executor, queryMods ...bob.Mod[*dialect.SelectQuery]) ({{ $modelName }}Slice, error) {
	return {{ $modelName }}EloquentHelper.Get(ctx, exec, queryMods...)
}

{{- if not $isView }}
// {{ $modelName }}FirstOrCreate finds or creates a {{ $modelName }}
func {{ $modelName }}FirstOrCreate(ctx context.Context, exec bob.Executor, setter *{{ $modelName }}Setter, queryMods ...bob.Mod[*dialect.SelectQuery]) (*{{ $modelName }}, bool, error) {
	return {{ $modelName }}EloquentHelper.FirstOrCreate(ctx, exec, setter, queryMods...)
}

// {{ $modelName }}FirstOrNew finds or returns a new {{ $modelName }} instance
func {{ $modelName }}FirstOrNew(ctx context.Context, exec bob.Executor, setter *{{ $modelName }}Setter, queryMods ...bob.Mod[*dialect.SelectQuery]) (*{{ $modelName }}, bool, error) {
	return {{ $modelName }}EloquentHelper.FirstOrNew(ctx, exec, setter, queryMods...)
}

// {{ $modelName }}UpdateOrCreate updates or creates a {{ $modelName }}
func {{ $modelName }}UpdateOrCreate(ctx context.Context, exec bob.Executor, setter *{{ $modelName }}Setter, queryMods ...bob.Mod[*dialect.SelectQuery]) (*{{ $modelName }}, bool, error) {
	return {{ $modelName }}EloquentHelper.UpdateOrCreate(ctx, exec, setter, queryMods...)
}
{{- end }}

// Chunk{{ $tAlias.UpPlural }} processes {{ $tAlias.UpPlural }} in batches
func Chunk{{ $tAlias.UpPlural }}(ctx context.Context, exec bob.Executor, size int, callback func({{ $modelName }}Slice) error, queryMods ...bob.Mod[*dialect.SelectQuery]) error {
	return {{ $modelName }}EloquentHelper.Chunk(ctx, exec, size, callback, queryMods...)
}

{{- if $pkConstraint }}
// Chunk{{ $tAlias.UpPlural }}ById processes {{ $tAlias.UpPlural }} in batches using ID
func Chunk{{ $tAlias.UpPlural }}ById(ctx context.Context, exec bob.Executor, size int, callback func({{ $modelName }}Slice) error, queryMods ...bob.Mod[*dialect.SelectQuery]) error {
	return {{ $modelName }}EloquentHelper.ChunkById(ctx, exec, size, callback, queryMods...)
}
{{- end }}



// Pluck{{ $tAlias.UpPlural }} retrieves column values
func Pluck{{ $tAlias.UpPlural }}(ctx context.Context, exec bob.Executor, column string, queryMods ...bob.Mod[*dialect.SelectQuery]) ([]interface{}, error) {
	return {{ $modelName }}EloquentHelper.Pluck(ctx, exec, column, queryMods...)
}

// Count{{ $tAlias.UpPlural }} counts {{ $tAlias.UpPlural }}
func Count{{ $tAlias.UpPlural }}(ctx context.Context, exec bob.Executor, queryMods ...bob.Mod[*dialect.SelectQuery]) (int64, error) {
	return {{ $modelName }}EloquentHelper.Count(ctx, exec, queryMods...)
}

// {{ $modelName }}Max returns the maximum value of a column
func {{ $modelName }}Max(ctx context.Context, exec bob.Executor, column string, queryMods ...bob.Mod[*dialect.SelectQuery]) (interface{}, error) {
	return {{ $modelName }}EloquentHelper.Max(ctx, exec, column, queryMods...)
}

// {{ $modelName }}Min returns the minimum value of a column
func {{ $modelName }}Min(ctx context.Context, exec bob.Executor, column string, queryMods ...bob.Mod[*dialect.SelectQuery]) (interface{}, error) {
	return {{ $modelName }}EloquentHelper.Min(ctx, exec, column, queryMods...)
}

// {{ $modelName }}Avg returns the average value of a column
func {{ $modelName }}Avg(ctx context.Context, exec bob.Executor, column string, queryMods ...bob.Mod[*dialect.SelectQuery]) (float64, error) {
	return {{ $modelName }}EloquentHelper.Avg(ctx, exec, column, queryMods...)
}

// {{ $modelName }}Sum returns the sum of a column
func {{ $modelName }}Sum(ctx context.Context, exec bob.Executor, column string, queryMods ...bob.Mod[*dialect.SelectQuery]) (float64, error) {
	return {{ $modelName }}EloquentHelper.Sum(ctx, exec, column, queryMods...)
}


// {{ $modelName }}CountWhere is an alias for Count{{ $tAlias.UpPlural }}
func {{ $modelName }}CountWhere(ctx context.Context, exec bob.Executor, queryMods ...bob.Mod[*dialect.SelectQuery]) (int64, error) {
	return {{ $modelName }}EloquentHelper.CountWhere(ctx, exec, queryMods...)
}

{{- if not $isView }}
// Create{{ $modelName }} creates a new {{ $modelName }}
func Create{{ $modelName }}(ctx context.Context, exec bob.Executor, setter *{{ $modelName }}Setter) (*{{ $modelName }}, error) {
	return {{ $modelName }}EloquentHelper.Create(ctx, exec, setter)
}

// Update{{ $tAlias.UpPlural }} performs a mass update
func Update{{ $tAlias.UpPlural }}(ctx context.Context, exec bob.Executor, setter *{{ $modelName }}Setter, queryMods ...bob.Mod[*dialect.UpdateQuery]) (int64, error) {
	return {{ $modelName }}EloquentHelper.UpdateQuery(ctx, exec, setter, queryMods...)
}


// Delete{{ $tAlias.UpPlural }} deletes {{ $tAlias.UpPlural }} matching the query
func Delete{{ $tAlias.UpPlural }}(ctx context.Context, exec bob.Executor, queryMods ...bob.Mod[*dialect.DeleteQuery]) (int64, error) {
	return {{ $modelName }}EloquentHelper.Delete(ctx, exec, queryMods...)
}

{{- if $pkConstraint }}
{{- $firstPKCol := index $pkConstraint.Columns 0 }}
{{- $col := $table.GetColumn $firstPKCol }}

// Destroy{{ $tAlias.UpPlural }} deletes {{ $tAlias.UpPlural }} by primary key(s)
func Destroy{{ $tAlias.UpPlural }}(ctx context.Context, exec bob.Executor, ids ...{{ $.Types.Get $.CurrentPackage $.Importer $col.Type }}) (int64, error) {
	return {{ $modelName }}EloquentHelper.Destroy(ctx, exec, ids...)
}
{{- end }}
{{- end }}

{{- end }}
{{- end }}
