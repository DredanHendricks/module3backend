// models/paymentModel.js
import { pool } from '../config/Db.js';

export const createPayment = async (paymentData) => {
    // Build an INSERT statement from the paymentData object's keys.
    const keys = Object.keys(paymentData)
    const values = Object.values(paymentData)
    const placeholders = keys.map(() => '?').join(', ')
    const sql = `INSERT INTO payments (${keys.join(', ')}) VALUES (${placeholders})`

    const [result] = await pool.query(sql, values)
    // adapter returns [{ insertId, affectedRows, rows }]
    return result.insertId
};