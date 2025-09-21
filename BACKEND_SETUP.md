# Garage Sale Backend Setup Guide

This guide will help you set up a Supabase backend for your Garage Sale iOS app to store user photos and manage API keys securely.

## 🎯 What You'll Get

- **Photo Storage**: Secure cloud storage for user photos
- **Database**: Structured storage for valuations and history
- **API Key Management**: Secure storage of marketplace API keys
- **Backend Service**: Node.js service for photo processing and valuations
- **iOS Integration**: Updated app to use the new backend

## 📋 Prerequisites

- [Supabase account](https://supabase.com) (free tier available)
- [OpenAI API key](https://platform.openai.com) (for image analysis)
- [eBay Developer account](https://developer.ebay.com) (optional, for real marketplace data)
- Node.js installed on your machine

## 🚀 Step-by-Step Setup

### Step 1: Create Supabase Project

1. **Go to [supabase.com](https://supabase.com)** and sign up/log in
2. **Click "New Project"**
3. **Configure your project**:
   - **Name**: `garage-sale-backend`
   - **Database Password**: Generate a strong password (save this!)
   - **Region**: Choose closest to your users
   - **Pricing Plan**: Start with Free tier
4. **Wait for setup** (2-3 minutes)

### Step 2: Get Your Project Credentials

1. **Go to Settings → API** in your Supabase dashboard
2. **Copy these values**:
   - **Project URL**: `https://your-project-id.supabase.co`
   - **anon public key**: `eyJ...` (starts with eyJ)
   - **service_role key**: `eyJ...` (keep this secret!)

### Step 3: Set Up Storage for Photos

1. **Go to Storage** in Supabase dashboard
2. **Click "New bucket"**:
   - **Name**: `user-photos`
   - **Public**: ✅ Check this
   - Click **"Create bucket"**
3. **Set up Row Level Security**:
   - Click on your `user-photos` bucket
   - Go to **"Policies"** tab
   - Click **"New Policy"**
   - **Policy name**: `Allow authenticated users to upload photos`
   - **Policy definition**:
   ```sql
   (auth.role() = 'authenticated')
   ```

### Step 4: Create Database Tables

1. **Go to SQL Editor** in Supabase dashboard
2. **Run this SQL** to create all necessary tables:

```sql
-- Enable Row Level Security
ALTER TABLE auth.users ENABLE ROW LEVEL SECURITY;

-- Create valuations table
CREATE TABLE public.valuations (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    photo_url TEXT NOT NULL,
    description TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create valuation_results table
CREATE TABLE public.valuation_results (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    valuation_id UUID REFERENCES public.valuations(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    subtitle TEXT,
    price DECIMAL(10,2) NOT NULL,
    currency_code TEXT DEFAULT 'USD',
    listing_url TEXT,
    thumbnail_url TEXT,
    listing_type TEXT CHECK (listing_type IN ('active', 'sold')),
    source TEXT NOT NULL,
    sold_date TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create API keys table
CREATE TABLE public.api_keys (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    service_name TEXT NOT NULL UNIQUE,
    api_key TEXT NOT NULL,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Enable RLS on all tables
ALTER TABLE public.valuations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.valuation_results ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.api_keys ENABLE ROW LEVEL SECURITY;

-- Create RLS policies
CREATE POLICY "Users can view own valuations" ON public.valuations
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own valuations" ON public.valuations
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own valuations" ON public.valuations
    FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Users can delete own valuations" ON public.valuations
    FOR DELETE USING (auth.uid() = user_id);

CREATE POLICY "Users can view own valuation results" ON public.valuation_results
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.valuations 
            WHERE valuations.id = valuation_results.valuation_id 
            AND valuations.user_id = auth.uid()
        )
    );

CREATE POLICY "Users can insert own valuation results" ON public.valuation_results
    FOR INSERT WITH CHECK (
        EXISTS (
            SELECT 1 FROM public.valuations 
            WHERE valuations.id = valuation_results.valuation_id 
            AND valuations.user_id = auth.uid()
        )
    );

CREATE POLICY "Service role can manage API keys" ON public.api_keys
    FOR ALL USING (auth.role() = 'service_role');
```

### Step 5: Add Your API Keys

1. **In SQL Editor**, add your API keys:

```sql
-- Insert your API keys (replace with your actual keys)
INSERT INTO public.api_keys (service_name, api_key) VALUES 
('openai', 'your-openai-api-key-here'),
('ebay_sandbox', 'your-ebay-sandbox-key-here');

-- You can add more services as needed
```

### Step 6: Set Up Backend Service

1. **Run the setup script**:
   ```bash
   ./setup-backend.sh
   ```

2. **Edit the `.env` file** in the `backend/` directory:
   ```env
   SUPABASE_URL=https://your-project-id.supabase.co
   SUPABASE_SERVICE_ROLE_KEY=your-service-role-key-here
   OPENAI_API_KEY=your-openai-api-key-here
   PORT=3000
   ```

### Step 7: Deploy Your Backend

**Option A: Deploy to Vercel (Recommended)**

1. **Install Vercel CLI**:
   ```bash
   npm i -g vercel
   ```

2. **Deploy**:
   ```bash
   cd backend
   vercel
   ```

3. **Set Environment Variables** in Vercel dashboard:
   - `SUPABASE_URL`
   - `SUPABASE_SERVICE_ROLE_KEY`
   - `OPENAI_API_KEY`

**Option B: Deploy to Railway**

1. **Create account** on [railway.app](https://railway.app)
2. **Connect your GitHub repo**
3. **Set environment variables** in Railway dashboard

### Step 8: Update iOS App

1. **Open your iOS project** in Xcode
2. **Update the backend URL** in `GarageSaleApp.swift`:
   ```swift
   let backendURL = "https://your-actual-backend-url.vercel.app"
   ```

3. **Build and run** your app

## 🔧 Testing Your Setup

1. **Test the backend**:
   ```bash
   curl https://your-backend-url.vercel.app/api/health
   ```

2. **Test photo upload** (you can use Postman or similar):
   ```bash
   curl -X POST https://your-backend-url.vercel.app/api/valuations \
     -F "photo=@test-image.jpg" \
     -F "userId=test-user-123" \
     -F "description=Test item"
   ```

## 🔐 Security Notes

- **Never commit API keys** to version control
- **Use environment variables** for all sensitive data
- **The service_role key** should only be used on the server
- **Row Level Security** ensures users can only access their own data

## 🚨 Troubleshooting

### Common Issues:

1. **"Could not find Package.swift"**: This is an Xcode project, not a Swift Package. Use Xcode to build and run.

2. **Backend returns 500 error**: Check your environment variables and API keys.

3. **Photos not uploading**: Verify your Supabase storage bucket is public and RLS policies are correct.

4. **iOS app can't connect**: Make sure your backend URL is correct and the service is deployed.

### Getting Help:

- Check the Supabase logs in your dashboard
- Check your deployment platform logs (Vercel/Railway)
- Verify all environment variables are set correctly

## 🎉 You're Done!

Your Garage Sale app now has:
- ✅ Cloud photo storage
- ✅ Secure API key management  
- ✅ Backend service for valuations
- ✅ Database for history
- ✅ iOS app integration

The app will now upload photos to Supabase, analyze them with OpenAI, and store the results in your database!
