import { Pool } from 'pg'
import { config } from 'dotenv'

config()

// A lightweight adapter so existing code using `pool.query(sql, params)` with
// MySQL-style `?` placeholders can continue to work with Postgres.
// It converts `?` into $1, $2, ... and returns [rows, fields] similar to mysql2.

function convertPlaceholders(sql) {
    let idx = 0
    return sql.replace(/\?/g, () => {
        idx += 1
        return `$${idx}`
    })
}

const poolClient = new Pool({
    host: process.env.host,
    user: process.env.user,
    password: process.env.password,
    database: process.env.database,
    port: process.env.DB_PORT ? parseInt(process.env.DB_PORT) : undefined,
    max: 10,
})

export const pool = {
    // query(sql, params) -> attempts to mimic mysql2 behaviour so existing code
    // that destructures responses continues to work. For SELECT it returns
    // [rows, fields]. For INSERT/UPDATE/DELETE it returns [{ insertId, affectedRows, rows }]
    query: async (sql, params = []) => {
        let converted = convertPlaceholders(sql)
        const verb = converted.trim().split(/\s+/)[0].toUpperCase()

        // For INSERT statements, ensure we RETURNING * so Postgres gives us the created row(s)
        if (verb === 'INSERT' && !/RETURNING\s+/i.test(converted)) {
            converted = `${converted} RETURNING *`
        }

        const res = await poolClient.query(converted, params)

        if (verb === 'SELECT') {
            return [res.rows, res.fields]
        }

        if (verb === 'INSERT') {
            const firstRow = res.rows && res.rows[0] ? res.rows[0] : null
            let insertId = null
            if (firstRow) {
                // try to find a sensible id column (ends with _id or id)
                const idKey = Object.keys(firstRow).find(k => /(_id$)|(^id$)/i.test(k)) || Object.keys(firstRow)[0]
                insertId = firstRow ? firstRow[idKey] : null
            }
            return [{ insertId, affectedRows: res.rowCount, rows: res.rows }]
        }

        // For UPDATE/DELETE and other DML, return an object with affectedRows
        return [{ affectedRows: res.rowCount, rows: res.rows }]
    },
    // execute is an alias for query
    execute: async (sql, params = []) => {
        return pool.query(sql, params)
    },
    // expose the underlying client for advanced usage
    _client: poolClient,
    // Provide a getConnection method to mimic mysql2's connection for transactions
    getConnection: async () => {
        const client = await poolClient.connect()
        let inTransaction = false

        return {
            query: async (sql, params = []) => {
                const converted = convertPlaceholders(sql)
                const res = await client.query(converted, params)
                return [res.rows, res.fields]
            },
            execute: async (sql, params = []) => {
                const converted = convertPlaceholders(sql)
                // For INSERT, add RETURNING * to get ids
                const verb = converted.trim().split(/\s+/)[0].toUpperCase()
                let execSql = converted
                if (verb === 'INSERT' && !/RETURNING\s+/i.test(converted)) execSql = `${converted} RETURNING *`
                const res = await client.query(execSql, params)
                if (verb === 'INSERT') {
                    const firstRow = res.rows && res.rows[0] ? res.rows[0] : null
                    const idKey = firstRow ? (Object.keys(firstRow).find(k => /(_id$)|(^id$)/i.test(k)) || Object.keys(firstRow)[0]) : null
                    const insertId = firstRow && idKey ? firstRow[idKey] : null
                    return [{ insertId, affectedRows: res.rowCount, rows: res.rows }]
                }
                return [{ affectedRows: res.rowCount, rows: res.rows }]
            },
            beginTransaction: async () => {
                await client.query('BEGIN')
                inTransaction = true
            },
            commit: async () => {
                if (inTransaction) await client.query('COMMIT')
                inTransaction = false
            },
            rollback: async () => {
                if (inTransaction) await client.query('ROLLBACK')
                inTransaction = false
            },
            release: () => client.release(),
            _client: client,
        }
    }
}

