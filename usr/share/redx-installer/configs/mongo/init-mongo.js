db = db.getSiblingDB('admin');
db.createUser({
    user: "redx",
    pwd: "XPp187QYjEjP5KP",
    roles: [{ role: "readWriteAnyDatabase", db: "admin" }],
});