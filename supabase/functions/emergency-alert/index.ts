import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

interface EmergencyAlertRequest {
  reportId: string
  title: string
  description: string
  location: string
  reporterName: string
  priority: string
  emergencyKeywords: string[]
  recipientNumbers?: string[]
  recipientWhatsApp?: string[]
}

interface TwilioConfig {
  accountSid: string
  authToken: string
  fromNumber: string
  fromWhatsApp: string
}

serve(async (req) => {
  // Handle CORS
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    // Parse request
    const { 
      reportId, 
      title, 
      description, 
      location, 
      reporterName, 
      priority,
      emergencyKeywords,
      recipientNumbers = [], 
      recipientWhatsApp = [] 
    }: EmergencyAlertRequest = await req.json()

    // Get Twilio configuration from environment
    const twilioConfig: TwilioConfig = {
      accountSid: Deno.env.get('TWILIO_ACCOUNT_SID') || '',
      authToken: Deno.env.get('TWILIO_AUTH_TOKEN') || '',
      fromNumber: Deno.env.get('TWILIO_FROM_NUMBER') || '',
      fromWhatsApp: Deno.env.get('TWILIO_WHATSAPP_FROM') || 'whatsapp:+14155238886'
    }

    // Validate Twilio configuration
    if (!twilioConfig.accountSid || !twilioConfig.authToken) {
      throw new Error('Missing Twilio configuration')
    }

    // Initialize Supabase client
    const supabaseUrl = Deno.env.get('SUPABASE_URL')!
    const supabaseKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
    const supabase = createClient(supabaseUrl, supabaseKey)

    // Get emergency contacts from database
    const { data: emergencyContacts, error: contactsError } = await supabase
      .from('emergency_contacts')
      .select('*')
      .eq('active', true)

    if (contactsError) {
      console.error('Error fetching emergency contacts:', contactsError)
    }

    // Combine provided numbers with database contacts
    const allPhoneNumbers = [
      ...recipientNumbers,
      ...(emergencyContacts?.map(contact => contact.phone_number) || [])
    ]

    const allWhatsAppNumbers = [
      ...recipientWhatsApp,
      ...(emergencyContacts?.map(contact => contact.whatsapp_number).filter(Boolean) || [])
    ]

    // Create emergency alert messages
    const timestamp = new Date().toLocaleString('en-IN', { 
      timeZone: 'Asia/Kolkata',
      dateStyle: 'medium',
      timeStyle: 'medium'
    })

    const smsMessage = `🚨 CIVIC EMERGENCY ALERT 🚨

Issue: ${title}
Priority: ${priority}
Location: ${location}
Reported by: ${reporterName}
Time: ${timestamp}

Keywords: ${emergencyKeywords.join(', ')}

Description: ${description}

IMMEDIATE ACTION REQUIRED!
Report ID: ${reportId}

- CivicVoice Emergency System`

    const whatsAppMessage = `🚨 *CIVIC EMERGENCY ALERT* 🚨

*Issue:* ${title}
*Priority:* ${priority}
*Location:* ${location}
*Reported by:* ${reporterName}
*Time:* ${timestamp}

*Keywords detected:* ${emergencyKeywords.join(', ')}

*Description:* ${description}

⚠️ *IMMEDIATE ACTION REQUIRED!*

Report ID: \`${reportId}\`

_Sent via CivicVoice Emergency System_`

    // Send SMS alerts
    const smsResults = []
    for (const phoneNumber of allPhoneNumbers) {
      try {
        const smsResponse = await fetch(`https://api.twilio.com/2010-04-01/Accounts/${twilioConfig.accountSid}/Messages.json`, {
          method: 'POST',
          headers: {
            'Authorization': `Basic ${btoa(`${twilioConfig.accountSid}:${twilioConfig.authToken}`)}`,
            'Content-Type': 'application/x-www-form-urlencoded',
          },
          body: new URLSearchParams({
            From: twilioConfig.fromNumber,
            To: phoneNumber,
            Body: smsMessage,
          }),
        })

        const smsResult = await smsResponse.json()
        smsResults.push({
          to: phoneNumber,
          success: smsResponse.ok,
          sid: smsResult.sid,
          error: smsResponse.ok ? null : smsResult.message
        })

        console.log(`SMS sent to ${phoneNumber}:`, smsResult.sid)
      } catch (error) {
        console.error(`Failed to send SMS to ${phoneNumber}:`, error)
        smsResults.push({
          to: phoneNumber,
          success: false,
          error: error.message
        })
      }
    }

    // Send WhatsApp alerts
    const whatsAppResults = []
    for (const whatsAppNumber of allWhatsAppNumbers) {
      try {
        const whatsAppResponse = await fetch(`https://api.twilio.com/2010-04-01/Accounts/${twilioConfig.accountSid}/Messages.json`, {
          method: 'POST',
          headers: {
            'Authorization': `Basic ${btoa(`${twilioConfig.accountSid}:${twilioConfig.authToken}`)}`,
            'Content-Type': 'application/x-www-form-urlencoded',
          },
          body: new URLSearchParams({
            From: twilioConfig.fromWhatsApp,
            To: `whatsapp:${whatsAppNumber}`,
            Body: whatsAppMessage,
          }),
        })

        const whatsAppResult = await whatsAppResponse.json()
        whatsAppResults.push({
          to: whatsAppNumber,
          success: whatsAppResponse.ok,
          sid: whatsAppResult.sid,
          error: whatsAppResponse.ok ? null : whatsAppResult.message
        })

        console.log(`WhatsApp sent to ${whatsAppNumber}:`, whatsAppResult.sid)
      } catch (error) {
        console.error(`Failed to send WhatsApp to ${whatsAppNumber}:`, error)
        whatsAppResults.push({
          to: whatsAppNumber,
          success: false,
          error: error.message
        })
      }
    }

    // Log emergency alert in database
    const { error: logError } = await supabase
      .from('emergency_logs')
      .insert({
        report_id: reportId,
        alert_type: 'twilio_notification',
        recipients_sms: allPhoneNumbers,
        recipients_whatsapp: allWhatsAppNumbers,
        sms_results: smsResults,
        whatsapp_results: whatsAppResults,
        message_content: {
          sms: smsMessage,
          whatsapp: whatsAppMessage
        },
        triggered_at: new Date().toISOString(),
        success: smsResults.some(r => r.success) || whatsAppResults.some(r => r.success)
      })

    if (logError) {
      console.error('Error logging emergency alert:', logError)
    }

    // Send push notifications to mobile apps (optional)
    try {
      const { error: pushError } = await supabase.functions.invoke('send-push-notification', {
        body: {
          title: '🚨 Emergency Alert',
          body: `${title} reported at ${location}`,
          data: {
            reportId,
            priority,
            isEmergency: true
          }
        }
      })

      if (pushError) {
        console.error('Error sending push notification:', pushError)
      }
    } catch (pushError) {
      console.error('Push notification service unavailable:', pushError)
    }

    return new Response(
      JSON.stringify({
        success: true,
        reportId,
        alertsSent: {
          sms: smsResults.filter(r => r.success).length,
          whatsapp: whatsAppResults.filter(r => r.success).length,
          total: smsResults.length + whatsAppResults.length
        },
        results: {
          sms: smsResults,
          whatsapp: whatsAppResults
        },
        timestamp: new Date().toISOString()
      }),
      {
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        status: 200,
      },
    )

  } catch (error) {
    console.error('Emergency alert function error:', error)
    
    return new Response(
      JSON.stringify({
        success: false,
        error: error.message,
        timestamp: new Date().toISOString()
      }),
      {
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        status: 500,
      },
    )
  }
})