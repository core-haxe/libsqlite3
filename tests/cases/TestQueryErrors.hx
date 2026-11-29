package cases;

import cases.util.RecordUtils;
import sqlite.Sqlite;
import sys.FileSystem;
import sys.io.File;
import utest.Assert;
import utest.Test;

class TestQueryErrors extends Test {
    static inline var FILE = "errors.db";

    function setup() {
        File.saveContent(FILE, "");
        var db = Sqlite.open(FILE);
        db.prepare("CREATE TABLE Names (id INTEGER PRIMARY KEY, name TEXT UNIQUE);").executeStatement();
        db.prepare("INSERT INTO Names (name) VALUES ('first')").executeStatement();
        db.close();
    }

    function teardown() {
        FileSystem.deleteFile(FILE);
    }

    function testFailingQueryThrows() {
        var db = Sqlite.open(FILE);

        var message:String = null;
        try {
            db.prepare("INSERT INTO Names (name) VALUES ('first') RETURNING id").executeQuery();
        } catch (e:haxe.Exception) {
            message = e.message;
        }
        Assert.notNull(message);
        Assert.isTrue(message.indexOf("UNIQUE constraint failed") != -1);

        var rs = RecordUtils.toArray(db.prepare("SELECT * FROM Names").executeQuery());
        Assert.equals(1, rs.length);

        db.close();
    }

    function testQueryReturningRowsStillWorks() {
        var db = Sqlite.open(FILE);

        var rs = RecordUtils.toArray(db.prepare("INSERT INTO Names (name) VALUES ('second') RETURNING id").executeQuery());
        Assert.equals(1, rs.length);
        Assert.equals(2, rs[0].id);

        var rs = RecordUtils.toArray(db.prepare("INSERT INTO Names (name) VALUES ('second') ON CONFLICT DO UPDATE SET name = excluded.name RETURNING id").executeQuery());
        Assert.equals(1, rs.length);
        Assert.equals(2, rs[0].id);

        db.close();
    }
}
