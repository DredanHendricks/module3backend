import supabase from '../config/supabase.js'

// Simple wrapper around Supabase client for common operations.
export const selectAll = async (table, cols = '*') => {
  const { data, error } = await supabase.from(table).select(cols)
  if (error) throw error
  return data
}

export const selectWhere = async (table, column, value, cols = '*') => {
  const { data, error } = await supabase.from(table).select(cols).eq(column, value)
  if (error) throw error
  return data
}

export const insertOne = async (table, payload) => {
  const { data, error } = await supabase.from(table).insert(payload).select()
  if (error) throw error
  return data // array of inserted rows
}

export const updateWhere = async (table, idCol, id, payload) => {
  const { data, error } = await supabase.from(table).update(payload).eq(idCol, id).select()
  if (error) throw error
  return data
}

export const deleteWhere = async (table, idCol, id) => {
  const { data, error } = await supabase.from(table).delete().eq(idCol, id)
  if (error) throw error
  return data
}

// Specialized: get products by audience with average rating and review count computed client-side
export const getProductsByAudienceWithRatings = async (audience) => {
  // fetch products and their reviews in one call using foreign table select
  // assumes product_reviews table has foreign key product_id
  const { data, error } = await supabase
    .from('products')
    .select('*, product_reviews(rating, review_id)')
    .eq('intended_audience', audience)

  if (error) throw error

  // compute average_rating and total_reviews per product
  const result = data.map(p => {
    const reviews = p.product_reviews || []
    const total_reviews = reviews.length
    const average_rating = total_reviews === 0 ? 0 : reviews.reduce((s, r) => s + (r.rating || 0), 0) / total_reviews
    // remove nested reviews from product for the response shape similar to previous
    const { product_reviews, ...prod } = p
    return { ...prod, average_rating, total_reviews }
  })

  return result
}

export default {
  selectAll,
  selectWhere,
  insertOne,
  updateWhere,
  deleteWhere,
  getProductsByAudienceWithRatings,
}
