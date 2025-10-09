-- Postgres-compatible schema for CAKE4DAYS
-- NOTE: Connect to the target database before running this file (psql -d your_db -f CAKE4DAYS_postgres.sql)

-- Create enum types
DROP TYPE IF EXISTS role_enum;
CREATE TYPE role_enum AS ENUM ('user', 'admin');

DROP TYPE IF EXISTS audience_enum;
CREATE TYPE audience_enum AS ENUM ('human', 'pet', 'POD');

DROP TYPE IF EXISTS order_type_enum;
CREATE TYPE order_type_enum AS ENUM ('standard', 'custom');

DROP TYPE IF EXISTS order_status_enum;
CREATE TYPE order_status_enum AS ENUM ('pending', 'paid', 'shipped', 'delivered', 'cancelled');

DROP TYPE IF EXISTS payment_status_enum;
CREATE TYPE payment_status_enum AS ENUM ('paid', 'pending', 'failed');

DROP TYPE IF EXISTS delivery_method_enum;
CREATE TYPE delivery_method_enum AS ENUM ('collection', 'delivery');

-- USERS
CREATE TABLE IF NOT EXISTS users (
    user_id SERIAL PRIMARY KEY,
    username VARCHAR(50) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    phone_number VARCHAR(20),
    role role_enum NOT NULL DEFAULT 'user',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    reset_token VARCHAR(255),
    reset_token_expiry BIGINT
);

-- PRODUCTS
CREATE TABLE IF NOT EXISTS products (
    product_id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    description TEXT,
    category VARCHAR(50),
    price NUMERIC(10,2) NOT NULL,
    stock_quantity INT DEFAULT 0,
    image_url VARCHAR(255),
    intended_audience audience_enum NOT NULL DEFAULT 'human',
    is_on_sale BOOLEAN NOT NULL DEFAULT FALSE,
    serves INT,
    preparation_time VARCHAR(50),
    allergens TEXT
);

-- PRODUCT VARIANTS
CREATE TABLE IF NOT EXISTS product_variants (
    variant_id SERIAL PRIMARY KEY,
    product_id INT NOT NULL REFERENCES products(product_id) ON DELETE CASCADE,
    variant_name VARCHAR(50),
    price_adjustment NUMERIC(10,2) DEFAULT 0.00
);

-- ORDERS
CREATE TABLE IF NOT EXISTS orders (
    order_id SERIAL PRIMARY KEY,
    user_id INT REFERENCES users(user_id) ON DELETE SET NULL,
    order_type order_type_enum NOT NULL DEFAULT 'standard',
    order_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    total_amount NUMERIC(10,2),
    status order_status_enum NOT NULL DEFAULT 'pending',
    order_number VARCHAR(50) UNIQUE
);

-- ORDER ITEMS
CREATE TABLE IF NOT EXISTS order_items (
    order_item_id SERIAL PRIMARY KEY,
    order_id INT NOT NULL REFERENCES orders(order_id) ON DELETE CASCADE,
    product_id INT NOT NULL REFERENCES products(product_id) ON DELETE CASCADE,
    quantity INT NOT NULL,
    price NUMERIC(10,2) NOT NULL
);

-- CUSTOM ORDER DETAILS
CREATE TABLE IF NOT EXISTS custom_order_details (
    custom_order_id SERIAL PRIMARY KEY,
    order_id INT NOT NULL REFERENCES orders(order_id) ON DELETE CASCADE,
    product_id INT REFERENCES products(product_id) ON DELETE SET NULL,
    event_type VARCHAR(50),
    event_date DATE,
    number_of_servings INT,
    budget_range VARCHAR(50),
    dietary_requirements TEXT,
    cake_type VARCHAR(50),
    preferred_flavours TEXT,
    special_requests TEXT,
    inspiration_image_url VARCHAR(255)
);

-- SHIPPING DETAILS
CREATE TABLE IF NOT EXISTS shipping_details (
    shipping_id SERIAL PRIMARY KEY,
    order_id INT NOT NULL REFERENCES orders(order_id) ON DELETE CASCADE,
    full_name VARCHAR(255) NOT NULL,
    email VARCHAR(100) NOT NULL,
    phone_number VARCHAR(20),
    street_address VARCHAR(255),
    city VARCHAR(100),
    state VARCHAR(100),
    zip_code VARCHAR(20),
    country VARCHAR(100),
    delivery_method delivery_method_enum NOT NULL
);

-- PAYMENTS
CREATE TABLE IF NOT EXISTS payments (
    payment_id SERIAL PRIMARY KEY,
    order_id INT NOT NULL REFERENCES orders(order_id) ON DELETE CASCADE,
    payment_method VARCHAR(50),
    amount_paid NUMERIC(10,2),
    payment_status payment_status_enum DEFAULT 'pending',
    payment_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- SHOPPING CART
CREATE TABLE IF NOT EXISTS shopping_cart (
    cart_id SERIAL PRIMARY KEY,
    user_id INT REFERENCES users(user_id) ON DELETE CASCADE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- CART ITEMS
CREATE TABLE IF NOT EXISTS cart_items (
    cart_item_id SERIAL PRIMARY KEY,
    cart_id INT NOT NULL REFERENCES shopping_cart(cart_id) ON DELETE CASCADE,
    product_id INT NOT NULL REFERENCES products(product_id) ON DELETE CASCADE,
    quantity INT NOT NULL
);

-- PRODUCT REVIEWS
CREATE TABLE IF NOT EXISTS product_reviews (
    review_id SERIAL PRIMARY KEY,
    user_id INT NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    product_id INT NOT NULL REFERENCES products(product_id) ON DELETE CASCADE,
    rating INT CHECK (rating BETWEEN 1 AND 5),
    review_text TEXT,
    review_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- SALES REPORTS
CREATE TABLE IF NOT EXISTS sales_reports (
    report_id SERIAL PRIMARY KEY,
    date_range_start DATE,
    date_range_end DATE,
    total_sales NUMERIC(10,2),
    total_orders INT,
    top_product_id INT REFERENCES products(product_id) ON DELETE SET NULL
);

-- USER ADDRESSES
CREATE TABLE IF NOT EXISTS user_addresses (
    address_id SERIAL PRIMARY KEY,
    user_id INT NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    street_address VARCHAR(255),
    city VARCHAR(100),
    state VARCHAR(100),
    zip_code VARCHAR(20),
    country VARCHAR(100),
    is_default BOOLEAN DEFAULT FALSE
);

-- WISHLISTS
CREATE TABLE IF NOT EXISTS wishlists (
    wishlist_id SERIAL PRIMARY KEY,
    user_id INT NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    product_id INT NOT NULL REFERENCES products(product_id) ON DELETE CASCADE,
    added_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- INDEXES
CREATE INDEX IF NOT EXISTS idx_user_email ON users(email);
CREATE INDEX IF NOT EXISTS idx_product_category ON products(category);
CREATE INDEX IF NOT EXISTS idx_product_audience ON products(intended_audience);
CREATE INDEX IF NOT EXISTS idx_product_variants_product_id ON product_variants(product_id);
CREATE INDEX IF NOT EXISTS idx_payments_order_id ON payments(order_id);
CREATE INDEX IF NOT EXISTS idx_orders_user_id ON orders(user_id);
CREATE INDEX IF NOT EXISTS idx_orders_status ON orders(status);
CREATE INDEX IF NOT EXISTS idx_order_items_order_id ON order_items(order_id);
CREATE INDEX IF NOT EXISTS idx_order_items_product_id ON order_items(product_id);
CREATE INDEX IF NOT EXISTS idx_shopping_cart_user_id ON shopping_cart(user_id);
CREATE INDEX IF NOT EXISTS idx_cart_items_cart_id ON cart_items(cart_id);
CREATE INDEX IF NOT EXISTS idx_cart_items_product_id ON cart_items(product_id);
CREATE INDEX IF NOT EXISTS idx_product_reviews_user_id ON product_reviews(user_id);
CREATE INDEX IF NOT EXISTS idx_product_reviews_product_id ON product_reviews(product_id);
CREATE INDEX IF NOT EXISTS idx_sales_reports_top_product_id ON sales_reports(top_product_id);
CREATE INDEX IF NOT EXISTS idx_user_addresses_user_id ON user_addresses(user_id);
CREATE INDEX IF NOT EXISTS idx_wishlists_user_id ON wishlists(user_id);
CREATE INDEX IF NOT EXISTS idx_wishlists_product_id ON wishlists(product_id);
CREATE INDEX IF NOT EXISTS idx_custom_order_details_order_id ON custom_order_details(order_id);
CREATE INDEX IF NOT EXISTS idx_shipping_details_order_id ON shipping_details(order_id);

-- Small sample data (optional)
INSERT INTO users (username, password_hash, email) VALUES ('SampleUser', 'hashed_password_placeholder', 'sampleuser@example.com') ON CONFLICT DO NOTHING;
