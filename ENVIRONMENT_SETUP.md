# Environment Variables Setup Guide

Your iOS app needs environment variables to connect to Supabase and your backend service.

## 🚨 Current Issue

Your app is not saving data to Supabase because:
1. **No environment variables are set** - The app can't find your Supabase credentials
2. **No user authentication** - Supabase requires authenticated users for RLS policies
3. **Wrong API endpoints** - The app was trying to use Supabase Edge Functions instead of your backend

## 🔧 How to Fix

### Option 1: Set Environment Variables in Xcode (Recommended for Development)

1. **Open your project in Xcode**
2. **Select your project** in the navigator
3. **Go to the target** (GarageSale)
4. **Click "Edit Scheme..."**
5. **Go to "Run" → "Arguments"**
6. **Add these Environment Variables**:

```
GARAGESALE_SUPABASE_URL = https://your-project-id.supabase.co
GARAGESALE_SUPABASE_ANON_KEY = your-anon-key-here
GARAGESALE_BACKEND_URL = https://your-backend-url.vercel.app
```

### Option 2: Create a Configuration File (For Production)

Create a `Config.plist` file in your app bundle:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>SUPABASE_URL</key>
    <string>https://your-project-id.supabase.co</string>
    <key>SUPABASE_ANON_KEY</key>
    <string>your-anon-key-here</string>
    <key>BACKEND_URL</key>
    <string>https://your-backend-url.vercel.app</string>
</dict>
</plist>
```

## 🔑 Where to Get Your Keys

### Supabase Credentials:
1. **Go to your Supabase project dashboard**
2. **Settings → API**
3. **Copy**:
   - **Project URL** → `GARAGESALE_SUPABASE_URL`
   - **anon public** key → `GARAGESALE_SUPABASE_ANON_KEY`

### Backend URL:
1. **Deploy your backend** (see `BACKEND_SETUP.md`)
2. **Copy the deployment URL** → `GARAGESALE_BACKEND_URL`

## 🧪 Test Your Configuration

Add this to your app to verify the configuration:

```swift
// In your app's main view
.onAppear {
    EnvironmentConfig.shared.printConfiguration()
}
```

## 🚨 Important Notes

1. **Never commit API keys** to version control
2. **Use different keys** for development and production
3. **The anon key is safe** to use in client apps
4. **The service role key** should only be used on your backend server

## 🔄 After Setting Environment Variables

1. **Clean and rebuild** your app in Xcode
2. **Run the RLS fix** in Supabase (see `supabase-fix-rls.sql`)
3. **Test photo upload** - it should now save to Supabase!

## 🐛 Troubleshooting

### "Supabase credentials not configured"
- Check that your environment variables are set correctly
- Make sure you're using the right variable names
- Restart Xcode after adding environment variables

### "Server returned an error (401)"
- Your Supabase anon key might be wrong
- Check that your RLS policies are updated (run the SQL fix)

### "Network error"
- Your backend URL might be wrong
- Make sure your backend is deployed and running
- Check that your backend has the correct environment variables set
