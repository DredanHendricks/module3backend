import dotenv from 'dotenv'
import { pool } from '../config/Db.js'

dotenv.config()

const run = async () => {
  try {
    console.log('Starting DB smoke test...')

    // Simple insert into users (username must be unique, so use timestamp)
    const username = `smoke_${Date.now()}`
    const email = `${username}@example.com`
    const [insertRes] = await pool.query('INSERT INTO users (username, password_hash, email) VALUES (?, ?, ?)', [username, 'pwd', email])
    console.log('Insert result:', insertRes)

    const insertedId = insertRes.insertId
    if (!insertedId) throw new Error('No insertId returned')

    const [rows] = await pool.query('SELECT * FROM users WHERE user_id = ?', [insertedId])
    console.log('Selected user:', rows[0])

    const [delRes] = await pool.query('DELETE FROM users WHERE user_id = ?', [insertedId])
    console.log('Delete result:', delRes)

    console.log('DB smoke test completed successfully')
    process.exit(0)
  } catch (err) {
    console.error('DB smoke test failed:', err)
    process.exit(1)
  }
}

run()
