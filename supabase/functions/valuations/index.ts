import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

serve(async (req) => {
  // Handle CORS preflight requests
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    // Create Supabase client
    const supabaseClient = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '',
    )

    // Get the request body
    const formData = await req.formData()
    const photo = formData.get('photo') as File
    const description = formData.get('description') as string
    const userId = formData.get('userId') as string

    if (!photo) {
      return new Response(
        JSON.stringify({ error: 'No photo provided' }),
        { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    if (!userId) {
      return new Response(
        JSON.stringify({ error: 'User ID required' }),
        { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    // Upload photo to Supabase Storage
    const fileName = `${userId}/${Date.now()}-${photo.name}`
    const { data: uploadData, error: uploadError } = await supabaseClient.storage
      .from('user-photos')
      .upload(fileName, photo)

    if (uploadError) {
      throw new Error(`Failed to upload photo: ${uploadError.message}`)
    }

    // Get public URL
    const { data: urlData } = supabaseClient.storage
      .from('user-photos')
      .getPublicUrl(fileName)

    // Mock analysis (replace with real OpenAI call later)
    const itemDescription = `Analyzed item: ${description || 'Unknown item'}`

    // Mock search results
    const searchResults = [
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
    ]

    // Save valuation to database
    const { data: valuation, error: valuationError } = await supabaseClient
      .from('valuations')
      .insert({
        user_id: userId,
        photo_url: urlData.publicUrl,
        description: description || itemDescription
      })
      .select()
      .single()

    if (valuationError) {
      throw new Error(`Failed to save valuation: ${valuationError.message}`)
    }

    // Save search results
    const resultsToInsert = searchResults.map(result => ({
      valuation_id: valuation.id,
      ...result
    }))

    const { error: resultsError } = await supabaseClient
      .from('valuation_results')
      .insert(resultsToInsert)

    if (resultsError) {
      console.error('Failed to save results:', resultsError)
    }

    // Return response
    return new Response(
      JSON.stringify({
        valuationId: valuation.id,
        photoUrl: urlData.publicUrl,
        itemDescription: itemDescription,
        results: searchResults
      }),
      { headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )

  } catch (error) {
    console.error('Valuation error:', error)
    return new Response(
      JSON.stringify({ error: error.message }),
      { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )
  }
})