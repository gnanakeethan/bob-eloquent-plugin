# Bob Eloquent Plugin - Quick Reference

## Retrieving Records

```go
// Get all records
users, err := AllUsers(ctx, db)

// Find by primary key (returns nil if not found)
user, err := FindUser(ctx, db, 1)

// Find by primary key or fail
user, err := FindUserOrFail(ctx, db, 1)

// Find by primary key or execute callback
user, err := FindUserOr(ctx, db, 1, func() (*User, error) {
    return defaultUser(), nil
})

// Find multiple by primary keys
users, err := FindManyUsers(ctx, db, []int64{1, 2, 3})

// Get first record (returns nil if not found)
user, err := FirstUser(ctx, db, sm.Where(...))

// Get first record or fail
user, err := FirstUserOrFail(ctx, db, sm.Where(...))

// Get first record or execute callback
user, err := FirstUserOr(ctx, db, callback, sm.Where(...))

// Shorthand: first where condition
user, err := FirstUserWhere(ctx, db, Users.Columns.Email.EQ(psql.Arg("email@example.com")))

// Get all matching records
users, err := GetUsers(ctx, db, sm.Where(...), sm.OrderBy(...))
```

## Creating Records

```go
// Create a new record
setter := &UserSetter{}
setter.Name.Set("John Doe")
setter.Email.Set("john@example.com")
user, err := CreateUser(ctx, db, setter)

// Find or create
user, created, err := UserFirstOrCreate(ctx, db, setter, sm.Where(...))
if created {
    fmt.Println("Created new user")
}

// Find or return new instance (not saved)
user, isNew, err := UserFirstOrNew(ctx, db, setter, sm.Where(...))
if isNew {
    // Need to manually save
}

// Update or create
user, created, err := UserUpdateOrCreate(ctx, db, setter, sm.Where(...))
```

## Updating Records

```go
// Mass update
setter := &UserSetter{}
setter.Active.Set(false)
affected, err := UpdateUsers(ctx, db, setter, 
    um.Where(Users.Columns.ID.EQ(psql.Arg(1))),
)

// Increment a column
affected, err := IncrementUser(ctx, db, "login_count", 1,
    um.Where(Users.Columns.ID.EQ(psql.Arg(1))),
)

// Decrement a column
affected, err := DecrementUser(ctx, db, "stock", 5,
    um.Where(Products.Columns.ID.EQ(psql.Arg(productID))),
)
```

## Deleting Records

```go
// Delete by primary key(s)
affected, err := DestroyUsers(ctx, db, 1)
affected, err := DestroyUsers(ctx, db, 1, 2, 3)

// Delete matching query
affected, err := DeleteUsers(ctx, db,
    dm.Where(Users.Columns.Active.EQ(psql.Arg(false))),
)
```

## Aggregates

```go
// Count records
total, err := CountUsers(ctx, db)
active, err := CountUsers(ctx, db, sm.Where(Users.Columns.Active.EQ(psql.Arg(true))))

// Maximum value
maxAge, err := UserMax(ctx, db, "age")
maxAge, err := UserMax(ctx, db, "age", sm.Where(...))

// Minimum value
minAge, err := UserMin(ctx, db, "age")

// Average value
avgAge, err := UserAvg(ctx, db, "age")

// Sum values
totalSales, err := OrderSum(ctx, db, "amount", sm.Where(...))
```

## Existence Checks

```go
// Check if exists
exists, err := UserExists(ctx, db, sm.Where(...))

// Alias
exists, err := UserExistsWhere(ctx, db, sm.Where(...))
```

## Batch Processing

```go
// Process in chunks (offset-based)
err := ChunkUsers(ctx, db, 100, func(users UsersSlice) error {
    for _, user := range users {
        // Process user
    }
    return nil
}, sm.Where(...))

// Process in chunks (ID-based, more reliable)
err := ChunkUsersById(ctx, db, 100, func(users UsersSlice) error {
    for _, user := range users {
        // Process user
    }
    return nil
}, sm.Where(...))
```

## Column Operations

```go
// Get single column value from first record
email, err := UserValue(ctx, db, "email", sm.Where(...))
if email != nil {
    fmt.Println(email.(string))
}

// Get all values of a column
emails, err := PluckUsers(ctx, db, "email", sm.Where(...))
for _, email := range emails {
    fmt.Println(email.(string))
}
```

## Query Helper Methods

```go
// These return bob.Mod that can be used in queries

// WHERE clause
UserEloquentHelper.Where(Users.Columns.Active.EQ(psql.Arg(true)))

// WHERE IN
UserEloquentHelper.WhereIn(Users.Columns.Role, 
    psql.Arg("admin"), psql.Arg("moderator"))

// WHERE NOT IN
UserEloquentHelper.WhereNotIn(Users.Columns.Status,
    psql.Arg("banned"), psql.Arg("suspended"))

// WHERE IS NULL
UserEloquentHelper.WhereNull(Users.Columns.DeletedAt)

// WHERE IS NOT NULL
UserEloquentHelper.WhereNotNull(Users.Columns.EmailVerifiedAt)

// ORDER BY
UserEloquentHelper.OrderBy(Users.Columns.CreatedAt)

// LIMIT
UserEloquentHelper.Limit(10)

// OFFSET
UserEloquentHelper.Offset(20)
```

## Common Patterns

### Check if record exists before creating

```go
exists, err := UserExists(ctx, db,
    sm.Where(Users.Columns.Email.EQ(psql.Arg("john@example.com"))),
)
if exists {
    return errors.New("user already exists")
}

setter := &UserSetter{}
setter.Email.Set("john@example.com")
user, err := CreateUser(ctx, db, setter)
```

### Get or create pattern

```go
setter := &UserSetter{}
setter.Email.Set("john@example.com")
setter.Name.Set("John Doe")

user, created, err := UserFirstOrCreate(ctx, db, setter,
    sm.Where(Users.Columns.Email.EQ(psql.Arg("john@example.com"))),
)
```

### Pagination

```go
page := 1
perPage := 20
offset := (page - 1) * perPage

users, err := GetUsers(ctx, db,
    sm.OrderBy(Users.Columns.CreatedAt).Desc(),
    sm.Limit(int64(perPage)),
    sm.Offset(int64(offset)),
)

total, err := CountUsers(ctx, db)
```

### Safe find with default

```go
user, err := FindUserOr(ctx, db, userID, func() (*User, error) {
    // Return default/guest user
    return &User{
        Name: "Guest",
        Email: "guest@example.com",
    }, nil
})
```

### Conditional updates

```go
setter := &UserSetter{}
setter.LastLoginAt.Set(time.Now())

affected, err := UpdateUsers(ctx, db, setter,
    um.Where(Users.Columns.ID.EQ(psql.Arg(userID))),
    um.Where(Users.Columns.Active.EQ(psql.Arg(true))),
)
if affected == 0 {
    return errors.New("user not found or inactive")
}
```

### Bulk delete with conditions

```go
// Delete inactive users older than 1 year
cutoffDate := time.Now().AddDate(-1, 0, 0)
affected, err := DeleteUsers(ctx, db,
    dm.Where(Users.Columns.Active.EQ(psql.Arg(false))),
    dm.Where(Users.Columns.LastLoginAt.LT(psql.Arg(cutoffDate))),
)
fmt.Printf("Deleted %d inactive users\n", affected)
```

### Process large dataset safely

```go
var totalProcessed int
err := ChunkUsersById(ctx, db, 1000, func(users UsersSlice) error {
    for _, user := range users {
        if err := sendEmail(user.Email); err != nil {
            log.Printf("Failed to send email to %s: %v", user.Email, err)
            continue
        }
        totalProcessed++
    }
    return nil
})
fmt.Printf("Processed %d users\n", totalProcessed)
```

## Error Handling

```go
// Non-failing methods return nil
user, err := FindUser(ctx, db, 1)
if err != nil {
    return fmt.Errorf("database error: %w", err)
}
if user == nil {
    return errors.New("user not found")
}

// Failing methods return error
user, err := FindUserOrFail(ctx, db, 1)
if err != nil {
    // err will contain "User not found" message
    return err
}
```

## Working with Transactions

```go
tx, err := db.BeginTx(ctx, nil)
if err != nil {
    return err
}
defer tx.Rollback()

// Use tx instead of db
user, err := CreateUser(ctx, tx, userSetter)
if err != nil {
    return err
}

profile, err := CreateProfile(ctx, tx, profileSetter)
if err != nil {
    return err
}

return tx.Commit()
```

## Performance Tips

1. **Use ChunkById for large datasets**: More reliable than Chunk
2. **Use Exists instead of Count**: Faster when you just need to know if records exist
3. **Use Pluck for single columns**: More efficient than fetching full models
4. **Batch operations**: Use FindMany, Destroy with multiple IDs
5. **Index your columns**: Especially those used in WHERE clauses

## Method Return Values

| Method | Returns | Notes |
|--------|---------|-------|
| All | slice, error | All records |
| Find | *Model, error | nil if not found |
| FindOrFail | *Model, error | error if not found |
| FindOr | *Model, error | calls callback if not found |
| FindMany | slice, error | multiple by IDs |
| First | *Model, error | nil if not found |
| FirstOrFail | *Model, error | error if not found |
| FirstOr | *Model, error | calls callback if not found |
| FirstWhere | *Model, error | nil if not found |
| Get | slice, error | matching records |
| FirstOrCreate | *Model, bool, error | bool = was created |
| FirstOrNew | *Model, bool, error | bool = is new (not saved) |
| UpdateOrCreate | *Model, bool, error | bool = was created |
| Create | *Model, error | new record |
| UpdateQuery | int64, error | affected rows |
| Delete | int64, error | affected rows |
| Destroy | int64, error | affected rows |
| Increment | int64, error | affected rows |
| Decrement | int64, error | affected rows |
| Count | int64, error | record count |
| Max | interface{}, error | nil if no records |
| Min | interface{}, error | nil if no records |
| Avg | float64, error | 0 if no records |
| Sum | float64, error | 0 if no records |
| Exists | bool, error | true if exists |
| Value | interface{}, error | nil if not found |
| Pluck | []interface{}, error | column values |
| Chunk | error | processes batches |
| ChunkById | error | processes batches |

## Import Requirements

```go
import (
    "context"
    "database/sql"
    
    "github.com/stephenafamo/bob"
    "github.com/stephenafamo/bob/dialect/psql"
    "github.com/stephenafamo/bob/dialect/psql/sm"  // Select mods
    "github.com/stephenafamo/bob/dialect/psql/um"  // Update mods
    "github.com/stephenafamo/bob/dialect/psql/dm"  // Delete mods
    
    "yourproject/internal/models"
)
```

## Two API Styles

```go
// Struct-based (method on helper)
user, err := UserEloquentHelper.FindID(ctx, db, 1)

// Package-level function (convenience)
user, err := FindUser(ctx, db, 1)

// Both are equivalent, use whichever fits your style
```
