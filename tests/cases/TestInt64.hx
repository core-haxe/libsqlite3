package cases;

import cases.util.RecordUtils;
import haxe.Int64;
import sqlite.Sqlite;
import sys.FileSystem;
import sys.io.File;
import utest.Assert;
import utest.Test;

class TestInt64 extends Test {
    static inline var FILE = "int64.db";

    function setup() {
        File.saveContent(FILE, "");
        var db = Sqlite.open(FILE);
        db.prepare("CREATE TABLE Numbers (id INTEGER PRIMARY KEY, value BIGINT);").executeStatement();
        db.close();
    }

    function teardown() {
        FileSystem.deleteFile(FILE);
    }

    function testSmallValuesStayInt() {
        var db = Sqlite.open(FILE);
        db.prepare("INSERT INTO Numbers (id, value) VALUES (1, 42), (2, -42), (3, 2147483647), (4, -2147483648)").executeStatement();

        var rs = RecordUtils.toArray(db.prepare("SELECT * FROM Numbers ORDER BY id").executeQuery());
        Assert.equals(4, rs.length);
        for (row in rs) {
            Assert.isTrue(row.value is Int);
        }
        Assert.equals(42, rs[0].value);
        Assert.equals(-42, rs[1].value);
        Assert.equals(2147483647, rs[2].value);
        Assert.equals(-2147483647 - 1, rs[3].value);

        db.close();
    }

    function testLargeValuesFromSql() {
        var db = Sqlite.open(FILE);
        db.prepare("INSERT INTO Numbers (id, value) VALUES (1, 1700000000000), (2, -1700000000000), (3, 2147483648), (4, 9223372036854775807)").executeStatement();

        var rs = RecordUtils.toArray(db.prepare("SELECT * FROM Numbers ORDER BY id").executeQuery());
        Assert.equals(4, rs.length);
        Assert.isTrue(Int64.parseString("1700000000000") == (rs[0].value : Int64));
        Assert.isTrue(Int64.parseString("-1700000000000") == (rs[1].value : Int64));
        Assert.isTrue(Int64.parseString("2147483648") == (rs[2].value : Int64));
        Assert.isTrue(Int64.parseString("9223372036854775807") == (rs[3].value : Int64));

        // a large value still converts to a Float, and prints, as the number it is
        var asFloat:Float = rs[0].value;
        Assert.equals(1700000000000.0, asFloat);
        Assert.equals("1700000000000", Std.string(rs[0].value));

        db.close();
    }

    function testBindInt64() {
        var db = Sqlite.open(FILE);
        var big = Int64.parseString("7234567890123456789");

        var stmt = db.prepare("INSERT INTO Numbers (id, value) VALUES (?, ?)");
        stmt.bindInt(1, 1);
        stmt.bindInt64(2, big);
        stmt.executeStatement();

        var stmt = db.prepare("SELECT * FROM Numbers WHERE value = ?");
        stmt.bindInt64(1, big);
        var rs = RecordUtils.toArray(stmt.executeQuery());
        Assert.equals(1, rs.length);
        Assert.equals(1, rs[0].id);
        Assert.isTrue(big == (rs[0].value : Int64));

        db.close();
    }
}
