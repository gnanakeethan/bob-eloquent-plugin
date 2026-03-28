# Bob ORM Eloquent-Style Helpers

This plugin generates Laravel Eloquent-style helper methods for Bob ORM models, providing a familiar and intuitive API for database operations.

## Table of Contents

- [Overview](#overview)
- [Retrieving Models](#retrieving-models)
- [Aggregates](#aggregates)
- [Existence Checks](#existence-checks)
- [Inserting and Updating](#inserting-and-updating)
- [Deleting Models](#deleting-models)
- [Query Helpers](#query-helpers)
- [Usage Examples](#usage-examples)

## Overview

The Eloquent plugin generates two types of APIs for each table:

1. **Struct-based methods**: `ModelEloquentHelper.Method()`
2. **Package-level functions**: `ModelMethod()` for convenient access

Both APIs provide the same functionality - choose the style that fits your codebase.

## Retrieving Models

### All()

Retrieve all records from a table:

```go
// Using struct
users, err := UserEloquentHelper.All(ctx, db)

// Using package function
users, err := AllUsers(ctx, db)
```

### Find()

Find a single record by primary key. Returns `nil` if not found (non-failing):

```go
user, err := FindUser(ctx, db, 1)
if err != nil {
    return err
}
if user == nil {
    // Not found
}
```

### FindOrFail()

Find a single record by primary key or return an error if not found:

```go
user, err := FindUserOrFail(ctx, db, 1)
if err != nil {
    // Returns error if not found
    return err
}
```

### FindOr()

Find a single record by primary key or execute a callback if not found:

```go
user, err := FindUserOr(ctx, db, 1, func() (*User, error) {
    return &User{Name: "Default User"}, nil
})
```

### FindMany()

Find multiple records by primary keys:

```go
users, err := FindManyUsers(ctx, db, []int64{1, 2, 3, 4, 5})
```

### First()

Retrieve the first record matching a query. Returns `nil` if not found (non-failing):

```go
user, err := FirstUser(ctx, db, 
    sm.Where(Users.Columns.Email.EQ(psql.Arg("john@example.com"))),
)
if user == nil {
    // Not found
}
```

### FirstOrFail()

Retrieve the first record matching a query or fail:

```go
user, err := FirstUserOrFail(ctx, db,
    sm.Where(Users.Columns.Active.EQ(psql.Arg(true))),
)
```

### FirstOr()

Retrieve the first record or execute a callback:

```go
user, err := FirstUserOr(ctx, db,
    func() (*User, error) {
        return CreateDefaultUser(ctx, db)
    },
    sm.Where(Users.Columns.Role.EQ(psql.Arg("admin"))),
)
```

### FirstWhere()

Shorthand for adding a WHERE clause and retrieving the first result:

```go
user, err := FirstUserWhere(ctx, db,
    Users.Columns.Email.EQ(psql.Arg("john@example.com")),
)
```

### Get()

Retrieve all records matching a query:

```go
users, err := GetUsers(ctx, db,
    sm.Where(Users.Columns.Active.EQ(psql.Arg(true))),
    sm.OrderBy(Users.Columns.CreatedAt).Desc(),
)
```

### FirstOrCreate()

Retrieve the first record matching a query or create a new one:

```go
setter := &UserSetter{}
setter.Name.Set("John Doe")
setter.Email.Set("john@example.com")

user, created, err := UserFirstOrCreate(ctx, db, setter,
    sm.Where(Users.Columns.Email.EQ(psql.Arg("john@example.com"))),
)
if created {
    fmt.Println("User was created")
} else {
    fmt.Println("User already existed")
}
```

### FirstOrNew()

Retrieve the first record or return a new instance (not persisted to database):

```go
setter := &UserSetter{}
setter.Name.Set("John Doe")
setter.Email.Set("john@example.com")

user, isNew, err := UserFirstOrNew(ctx, db, setter,
    sm.Where(Users.Columns.Email.EQ(psql.Arg("john@example.com"))),
)
if isNew {
    // user is a new instance, not yet saved to database
    // You need to call Insert to save it
}
```

### UpdateOrCreate()

Update the first record matching a query or create a new one:

```go
setter := &UserSetter{}
setter.Name.Set("John Doe")
setter.Email.Set("john@example.com")
setter.Active.Set(true)

user, created, err := UserUpdateOrCreate(ctx, db, setter,
    sm.Where(Users.Columns.Email.EQ(psql.Arg("john@example.com"))),
)
```

### Chunk()

Process large datasets in batches to reduce memory usage:

```go
err := ChunkUsers(ctx, db, 100, func(users UsersSlice) error {
    for _, user := range users {
        // Process each user
        fmt.Println(user.Name)
    }
    return nil
},
    sm.Where(Users.Columns.Active.EQ(psql.Arg(true))),
)
```

### ChunkById()

Process records in batches using ID-based pagination (more reliable than offset-based):

```go
err := ChunkUsersById(ctx, db, 100, func(users UsersSlice) error {
    for _, user := range users {
        // Process each user
        if err := processUser(user); err != nil {
            return err
        }
    }
    return nil
})
```

### Value()

Get a single column value from the first matching record:

```go
email, err := UserValue(ctx, db, "email",
    sm.Where(Users.Columns.ID.EQ(psql.Arg(1))),
)
if email != nil {
    fmt.Println(email.(string))
}
```

### Pluck()

Get all values of a single column:

```go
emails, err := PluckUsers(ctx, db, "email",
    sm.Where(Users.Columns.Active.EQ(psql.Arg(true))),
)
for _, email := range emails {
    fmt.Println(email.(string))
}
```

## Aggregates

### Count()

Count all records or records matching a query:

```go
// Count all users
total, err := CountUsers(ctx, db)

// Count active users
activeCount, err := CountUsers(ctx, db,
    sm.Where(Users.Columns.Active.EQ(psql.Arg(true))),
)
```

### Max()

Get the maximum value of a column:

```go
maxAge, err := UserMax(ctx, db, "age",
    sm.Where(Users.Columns.Active.EQ(psql.Arg(true))),
)
if maxAge != nil {
    fmt.Printf("Maximum age: %v\n", maxAge)
}
```

### Min()

Get the minimum value of a column:

```go
minAge, err := UserMin(ctx, db, "age",
    sm.Where(Users.Columns.Active.EQ(psql.Arg(true))),
)
```

### Avg()

Get the average value of a column:

```go
avgAge, err := UserAvg(ctx, db, "age",
    sm.Where(Users.Columns.Active.EQ(psql.Arg(true))),
)
fmt.Printf("Average age: %.2f\n", avgAge)
```

### Sum()

Get the sum of a column:

```go
totalSales, err := OrderSum(ctx, db, "amount",
    sm.Where(Orders.Columns.Status.EQ(psql.Arg("completed"))),
)
fmt.Printf("Total sales: %.2f\n", totalSales)
```

## Existence Checks

### Exists()

Check if any records exist matching a query:

```go
exists, err := UserExists(ctx, db,
    sm.Where(Users.Columns.Email.EQ(psql.Arg("john@example.com"))),
)
if exists {
    fmt.Println("User with this email already exists")
}
```

### ExistsWhere()

Alias for `Exists()` (for backward compatibility):

```go
exists, err := UserExistsWhere(ctx, db,
    sm.Where(Users.Columns.Active.EQ(psql.Arg(true))),
)
```

## Inserting and Updating

### Create()

Insert a new record:

```go
setter := &UserSetter{}
setter.Name.Set("John Doe")
setter.Email.Set("john@example.com")
setter.Active.Set(true)

user, err := CreateUser(ctx, db, setter)
if err != nil {
    return err
}
fmt.Printf("Created user with ID: %d\n", user.ID)
```

### UpdateQuery()

Perform a mass update on records matching a query:

```go
setter := &UserSetter{}
setter.Active.Set(false)

affected, err := UpdateUsers(ctx, db, setter,
    um.Where(Users.Columns.LastLoginAt.LT(psql.Arg(oldDate))),
)
fmt.Printf("Deactivated %d users\n", affected)
```

### Increment()

Increment a column value:

```go
// Increment login count by 1
affected, err := IncrementUser(ctx, db, "login_count", 1,
    um.Where(Users.Columns.ID.EQ(psql.Arg(1))),
)

// Increment points by 10 for active users
affected, err := IncrementUser(ctx, db, "points", 10,
    um.Where(Users.Columns.Active.EQ(psql.Arg(true))),
)
```

### Decrement()

Decrement a column value:

```go
// Decrement stock by 1
affected, err := DecrementProduct(ctx, db, "stock", 1,
    um.Where(Products.Columns.ID.EQ(psql.Arg(productID))),
)
```

## Deleting Models

### Delete()

Delete records matching a query:

```go
affected, err := DeleteUsers(ctx, db,
    dm.Where(Users.Columns.Active.EQ(psql.Arg(false))),
    dm.Where(Users.Columns.LastLoginAt.LT(psql.Arg(oldDate))),
)
fmt.Printf("Deleted %d inactive users\n", affected)
```

### Destroy()

Delete records by primary key(s):

```go
// Delete single record
affected, err := DestroyUsers(ctx, db, 1)

// Delete multiple records
affected, err := DestroyUsers(ctx, db, 1, 2, 3, 4, 5)
```

## Query Helpers

The Eloquent helper provides convenience methods for building common query conditions:

### Where()

Add a WHERE clause:

```go
mod := UserEloquentHelper.Where(Users.Columns.Active.EQ(psql.Arg(true)))
```

### WhereIn()

Add a WHERE IN clause:

```go
mod := UserEloquentHelper.WhereIn(
    Users.Columns.Role,
    psql.Arg("admin"),
    psql.Arg("moderator"),
)
```

### WhereNotIn()

Add a WHERE NOT IN clause:

```go
mod := UserEloquentHelper.WhereNotIn(
    Users.Columns.Status,
    psql.Arg("banned"),
    psql.Arg("suspended"),
)
```

### WhereNull()

Add a WHERE IS NULL clause:

```go
mod := UserEloquentHelper.WhereNull(Users.Columns.DeletedAt)
```

### WhereNotNull()

Add a WHERE IS NOT NULL clause:

```go
mod := UserEloquentHelper.WhereNotNull(Users.Columns.EmailVerifiedAt)
```

### OrderBy()

Add an ORDER BY clause:

```go
mod := UserEloquentHelper.OrderBy(Users.Columns.CreatedAt)
```

### Limit()

Add a LIMIT clause:

```go
mod := UserEloquentHelper.Limit(10)
```

### Offset()

Add an OFFSET clause:

```go
mod := UserEloquentHelper.Offset(20)
```

## Usage Examples

### Complete CRUD Example

```go
package main

import (
    "context"
    "database/sql"
    "fmt"
    "log"

    _ "github.com/lib/pq"
    "github.com/stephenafamo/bob/dialect/psql"
    "github.com/stephenafamo/bob/dialect/psql/sm"
    "github.com/stephenafamo/bob/dialect/psql/um"
    "github.com/stephenafamo/bob/dialect/psql/dm"
    "yourproject/internal/models"
)

func main() {
    db, err := sql.Open("postgres", "postgres://user:pass@localhost/db")
    if err != nil {
        log.Fatal(err)
    }
    defer db.Close()

    ctx := context.Background()

    // CREATE
    setter := &models.UserSetter{}
    setter.Name.Set("John Doe")
    setter.Email.Set("john@example.com")
    setter.Active.Set(true)

    user, err := models.CreateUser(ctx, db, setter)
    if err != nil {
        log.Fatal(err)
    }
    fmt.Printf("Created user: %+v\n", user)

    // READ - Find by ID
    found, err := models.FindUser(ctx, db, user.ID)
    if err != nil {
        log.Fatal(err)
    }
    fmt.Printf("Found user: %+v\n", found)

    // READ - Find with conditions
    activeUser, err := models.FirstUserWhere(ctx, db,
        models.Users.Columns.Email.EQ(psql.Arg("john@example.com")),
    )
    fmt.Printf("Active user: %+v\n", activeUser)

    // UPDATE
    updateSetter := &models.UserSetter{}
    updateSetter.Name.Set("John Smith")

    affected, err := models.UpdateUsers(ctx, db, updateSetter,
        um.Where(models.Users.Columns.ID.EQ(psql.Arg(user.ID))),
    )
    fmt.Printf("Updated %d users\n", affected)

    // AGGREGATE
    count, err := models.CountUsers(ctx, db,
        sm.Where(models.Users.Columns.Active.EQ(psql.Arg(true))),
    )
    fmt.Printf("Active users count: %d\n", count)

    // DELETE
    affected, err = models.DestroyUsers(ctx, db, user.ID)
    fmt.Printf("Deleted %d users\n", affected)
}
```

### Batch Processing Example

```go
func processAllUsers(ctx context.Context, db *sql.DB) error {
    return models.ChunkUsersById(ctx, db, 1000, func(users models.UsersSlice) error {
        for _, user := range users {
            // Process each user
            if err := sendEmail(user.Email); err != nil {
                return fmt.Errorf("failed to send email to %s: %w", user.Email, err)
            }
        }
        return nil
    })
}
```

### First-or-Create Pattern

```go
func getOrCreateUser(ctx context.Context, db *sql.DB, email string) (*models.User, error) {
    setter := &models.UserSetter{}
    setter.Email.Set(email)
    setter.Name.Set("New User")
    setter.Active.Set(true)

    user, created, err := models.UserFirstOrCreate(ctx, db, setter,
        sm.Where(models.Users.Columns.Email.EQ(psql.Arg(email))),
    )
    if err != nil {
        return nil, err
    }

    if created {
        fmt.Println("Created new user")
    } else {
        fmt.Println("User already existed")
    }

    return user, nil
}
```

### Complex Query Example

```go
func getActiveAdminUsers(ctx context.Context, db *sql.DB) (models.UsersSlice, error) {
    return models.GetUsers(ctx, db,
        sm.Where(models.Users.Columns.Active.EQ(psql.Arg(true))),
        sm.Where(models.Users.Columns.Role.EQ(psql.Arg("admin"))),
        sm.Where(models.Users.Columns.EmailVerifiedAt.IsNotNull()),
        sm.OrderBy(models.Users.Columns.CreatedAt).Desc(),
        sm.Limit(10),
    )
}
```

### Increment/Decrement Example

```go
func incrementUserPoints(ctx context.Context, db *sql.DB, userID int64, points int) error {
    affected, err := models.IncrementUser(ctx, db, "points", points,
        um.Where(models.Users.Columns.ID.EQ(psql.Arg(userID))),
    )
    if err != nil {
        return err
    }
    if affected == 0 {
        return fmt.Errorf("user not found")
    }
    return nil
}
```

### Aggregation Example

```go
func getUserStatistics(ctx context.Context, db *sql.DB) error {
    total, err := models.CountUsers(ctx, db)
    if err != nil {
        return err
    }

    avgAge, err := models.UserAvg(ctx, db, "age")
    if err != nil {
        return err
    }

    maxPoints, err := models.UserMax(ctx, db, "points")
    if err != nil {
        return err
    }

    fmt.Printf("Total users: %d\n", total)
    fmt.Printf("Average age: %.2f\n", avgAge)
    fmt.Printf("Max points: %v\n", maxPoints)

    return nil
}
```

## Benefits

### Familiar API

If you're coming from Laravel/PHP, these helpers provide a familiar API that reduces the learning curve.

### Type Safety

Unlike Laravel's dynamic approach, Bob with these helpers provides full compile-time type safety while maintaining a similar API.

### Memory Efficiency

Methods like `Chunk()` and `ChunkById()` help process large datasets without loading everything into memory at once.

### Flexibility

You can mix Eloquent-style helpers with raw Bob queries. The helpers are just convenience wrappers around Bob's powerful query builder.

### No Magic

Unlike Laravel's Eloquent which uses PHP's magic methods, these helpers are generated code you can inspect, debug, and customize.

## Views Support

Views (tables without primary keys) have limited support:

- ✅ All read operations (All, First, Get, Count, etc.)
- ✅ Aggregates (Count, Max, Min, Avg, Sum)
- ✅ Existence checks (Exists)
- ❌ Create, Update, Delete operations (not applicable to views)
- ❌ FindOrFail, FindMany (require primary key)

## Best Practices

1. **Use Context**: Always pass a context for cancellation and timeout support.

2. **Handle Nil Returns**: Methods like `Find()` and `First()` return `nil` when not found - always check before dereferencing.

3. **Prefer ChunkById over Chunk**: For large datasets, `ChunkById()` is more reliable as it doesn't suffer from offset-based pagination issues.

4. **Use Transactions**: For operations that need atomicity, wrap calls in database transactions.

5. **Check Affected Rows**: When using `Update()`, `Delete()`, or `Destroy()`, check the affected row count to ensure the operation succeeded.

6. **Reuse Setters**: You can reuse setter objects, but be aware that values accumulate unless you create a new setter.

## Comparison with Laravel Eloquent

| Laravel Eloquent | Bob Eloquent Plugin | Notes |
|------------------|---------------------|-------|
| `Model::all()` | `AllModels(ctx, db)` | Returns all records |
| `Model::find($id)` | `FindModel(ctx, db, id)` | Returns nil if not found |
| `Model::findOrFail($id)` | `FindModelOrFail(ctx, db, id)` | Errors if not found |
| `Model::first()` | `FirstModel(ctx, db, mods...)` | First matching record |
| `Model::firstWhere()` | `FirstModelWhere(ctx, db, expr)` | Shorthand for where + first |
| `Model::create()` | `CreateModel(ctx, db, setter)` | Insert new record |
| `Model::where()->update()` | `UpdateModels(ctx, db, setter, mods...)` | Mass update |
| `Model::destroy($ids)` | `DestroyModels(ctx, db, ids...)` | Delete by IDs |
| `Model::count()` | `CountModels(ctx, db, mods...)` | Count records |
| `Model::chunk()` | `ChunkModels(ctx, db, size, callback, mods...)` | Process in batches |
| `$model->increment()` | `IncrementModel(ctx, db, col, amount, mods...)` | Increment column |
| `$model->decrement()` | `DecrementModel(ctx, db, col, amount, mods...)` | Decrement column |

Key differences:
- Bob requires explicit context and executor (connection/transaction)
- Bob uses compile-time type safety (no magic methods)
- Bob uses generated setters instead of array/struct hydration
- Bob returns multiple values (result, created/updated flag, error) for operations like FirstOrCreate

## License

This plugin is part of the Bob ORM project and follows the same license.