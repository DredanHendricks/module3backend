import { createClient } from '@supabase/supabase-js'
import dotenv from 'dotenv'

dotenv.config()

const supabaseUrl = process.env.SUPABASE_URL
const supabaseKey = process.env.SUPABASE_KEY

if (!supabaseUrl || !supabaseKey) {
  console.warn('Supabase URL or KEY not set in environment. Set SUPABASE_URL and SUPABASE_KEY to use Supabase features.')
}

export const supabase = createClient(supabaseUrl || '', supabaseKey || '')

export default supabase
