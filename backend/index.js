const express = require('express');
const multer = require('multer');
const { createClient } = require('@supabase/supabase-js');
const axios = require('axios');
const OpenAI = require('openai');
const cors = require('cors');
require('dotenv').config();

const app = express();
const PORT = process.env.PORT || 3000;

// Initialize Supabase client
const supabase = createClient(
  process.env.SUPABASE_URL,
  process.env.SUPABASE_SERVICE_ROLE_KEY
);

// Initialize OpenAI
const openai = new OpenAI({
  apiKey: process.env.OPENAI_API_KEY,
});

// Middleware
app.use(cors());
app.use(express.json());

// Configure multer for file uploads
const upload = multer({
  storage: multer.memoryStorage(),
  limits: {
    fileSize: 10 * 1024 * 1024, // 10MB limit
  },
});

// Analyze image with OpenAI Vision
async function analyzeImage(imageBuffer, description = '') {
  try {
    const base64Image = imageBuffer.toString('base64');
    
    const response = await openai.chat.completions.create({
      model: "gpt-4-vision-preview",
      messages: [
        {
          role: "user",
          content: [
            {
              type: "text",
              text: `Analyze this image and identify what item this is. ${description ? `Additional context: ${description}` : ''} 
                     Provide a detailed description of the item including brand, model, condition, and any distinguishing features.
                     Focus on details that would help find similar items for sale online.`
            },
            {
              type: "image_url",
              image_url: {
                url: `data:image/jpeg;base64,${base64Image}`
              }
            }
          ]
        }
      ],
      max_tokens: 500
    });

    return response.choices[0].message.content;
  } catch (error) {
    console.error('OpenAI API error:', error);
    throw new Error('Failed to analyze image');
  }
}

// Search eBay for similar items (mock implementation)
async function searchEbay(itemDescription) {
  const mockResults = [
    {
      id: "mock-1",
      title: "Vintage Item Based on Description",
      subtitle: "Good Condition",
      price: 25.99,
      currencyCode: "USD",
      listingURL: "https://www.ebay.com/itm/mock-listing-1",
      thumbnailURL: "https://via.placeholder.com/150",
      listingType: "active",
      source: "eBay",
      soldDate: null
    },
    {
      id: "mock-2", 
      title: "Similar Item - Recently Sold",
      subtitle: "Used Condition",
      price: 18.50,
      currencyCode: "USD",
      listingURL: "https://www.ebay.com/itm/mock-listing-2",
      thumbnailURL: "https://via.placeholder.com/150",
      listingType: "sold",
      source: "eBay",
      soldDate: new Date(Date.now() - 7 * 24 * 60 * 60 * 1000).toISOString()
    }
  ];

  return mockResults;
}

// Upload photo to Supabase Storage
async function uploadPhoto(file, userId) {
  const fileName = `${userId}/${Date.now()}-${file.originalname}`;
  
  const { data, error } = await supabase.storage
    .from('user-photos')
    .upload(fileName, file.buffer, {
      contentType: file.mimetype,
      upsert: false
    });

  if (error) {
    throw new Error(`Failed to upload photo: ${error.message}`);
  }

  // Get public URL
  const { data: urlData } = supabase.storage
    .from('user-photos')
    .getPublicUrl(fileName);

  return urlData.publicUrl;
}

// Main valuation endpoint
app.post('/api/valuations', upload.single('photo'), async (req, res) => {
  try {
    const { description, userId } = req.body;
    const photo = req.file;

    if (!photo) {
      return res.status(400).json({ error: 'No photo provided' });
    }

    if (!userId) {
      return res.status(400).json({ error: 'User ID required' });
    }

    // Upload photo to Supabase Storage
    const photoUrl = await uploadPhoto(photo, userId);

    // Analyze image with OpenAI
    const itemDescription = await analyzeImage(photo.buffer, description);

    // Search for similar items (mock for now)
    const searchResults = await searchEbay(itemDescription);

    // Save valuation to database
    const { data: valuation, error: valuationError } = await supabase
      .from('valuations')
      .insert({
        user_id: userId,
        photo_url: photoUrl,
        description: description || itemDescription
      })
      .select()
      .single();

    if (valuationError) {
      throw new Error(`Failed to save valuation: ${valuationError.message}`);
    }

    // Save search results
    const resultsToInsert = searchResults.map(result => ({
      valuation_id: valuation.id,
      ...result
    }));

    const { error: resultsError } = await supabase
      .from('valuation_results')
      .insert(resultsToInsert);

    if (resultsError) {
      console.error('Failed to save results:', resultsError);
    }

    // Return response
    res.json({
      valuationId: valuation.id,
      photoUrl: photoUrl,
      itemDescription: itemDescription,
      results: searchResults
    });

  } catch (error) {
    console.error('Valuation error:', error);
    res.status(500).json({ error: error.message });
  }
});

// Get user's valuation history
app.get('/api/valuations/:userId', async (req, res) => {
  try {
    const { userId } = req.params;

    const { data: valuations, error } = await supabase
      .from('valuations')
      .select(`
        *,
        valuation_results (*)
      `)
      .eq('user_id', userId)
      .order('created_at', { ascending: false });

    if (error) {
      throw new Error(`Failed to fetch valuations: ${error.message}`);
    }

    res.json(valuations);
  } catch (error) {
    console.error('History error:', error);
    res.status(500).json({ error: error.message });
  }
});

// Health check endpoint
app.get('/api/health', (req, res) => {
  res.json({ status: 'OK', timestamp: new Date().toISOString() });
});

app.listen(PORT, () => {
  console.log(`Garage Sale Backend running on port ${PORT}`);
});
