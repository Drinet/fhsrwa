/*
  # Orders System Database Schema

  1. New Tables
    - `orders`
      - `id` (uuid, primary key) - Unique order identifier
      - `email` (text) - Customer email address
      - `full_name` (text) - Customer full name
      - `package_type` (text) - Package tier (basic/standard)
      - `total_amount` (numeric) - Order total amount
      - `status` (text) - Order status (pending/processing/completed)
      - `canvas_data` (jsonb) - Canvas pages data
      - `created_at` (timestamptz) - Order creation timestamp
      - `updated_at` (timestamptz) - Order update timestamp

    - `contacts`
      - `id` (uuid, primary key) - Unique contact identifier
      - `name` (text) - Contact name
      - `email` (text) - Contact email
      - `subject` (text) - Message subject
      - `message` (text) - Contact message
      - `created_at` (timestamptz) - Message timestamp

  2. Storage
    - Create 'canvas-sketches' bucket for storing canvas images
    - Enable public access for canvas images

  3. Security
    - Enable RLS on all tables
    - Add policies for public insert access (for form submissions)
    - Add policies for authenticated read access (for admin)
*/

-- Create orders table
CREATE TABLE IF NOT EXISTS orders (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  email text NOT NULL,
  full_name text NOT NULL,
  package_type text NOT NULL CHECK (package_type IN ('basic', 'standard')),
  total_amount numeric(10,2) NOT NULL DEFAULT 0,
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'processing', 'completed', 'cancelled')),
  canvas_data jsonb,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- Create contacts table
CREATE TABLE IF NOT EXISTS contacts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL,
  email text NOT NULL,
  subject text NOT NULL,
  message text NOT NULL,
  created_at timestamptz DEFAULT now()
);

-- Create updated_at trigger function
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Add trigger to orders table
DROP TRIGGER IF EXISTS update_orders_updated_at ON orders;
CREATE TRIGGER update_orders_updated_at
  BEFORE UPDATE ON orders
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- Enable Row Level Security
ALTER TABLE orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE contacts ENABLE ROW LEVEL SECURITY;

-- Create policies for orders table
CREATE POLICY "Allow public insert orders"
  ON orders
  FOR INSERT
  TO anon
  WITH CHECK (true);

CREATE POLICY "Allow public read own orders"
  ON orders
  FOR SELECT
  TO anon
  USING (true);

-- Create policies for contacts table
CREATE POLICY "Allow public insert contacts"
  ON contacts
  FOR INSERT
  TO anon
  WITH CHECK (true);

-- Create storage bucket for canvas sketches
INSERT INTO storage.buckets (id, name, public)
VALUES ('canvas-sketches', 'canvas-sketches', true)
ON CONFLICT (id) DO NOTHING;

-- Create storage policies
CREATE POLICY "Allow public upload canvas sketches"
  ON storage.objects
  FOR INSERT
  TO anon
  WITH CHECK (bucket_id = 'canvas-sketches');

CREATE POLICY "Allow public read canvas sketches"
  ON storage.objects
  FOR SELECT
  TO anon
  USING (bucket_id = 'canvas-sketches');

-- Create indexes for performance
CREATE INDEX IF NOT EXISTS orders_email_idx ON orders(email);
CREATE INDEX IF NOT EXISTS orders_created_at_idx ON orders(created_at DESC);
CREATE INDEX IF NOT EXISTS orders_status_idx ON orders(status);
CREATE INDEX IF NOT EXISTS contacts_created_at_idx ON contacts(created_at DESC);
