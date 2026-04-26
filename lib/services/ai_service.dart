import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ParsedOrderItem {
  final String itemName;
  final int quantity;
  final String? specialInstructions;

  ParsedOrderItem({
    required this.itemName,
    required this.quantity,
    this.specialInstructions,
  });

  factory ParsedOrderItem.fromJson(Map<String, dynamic> json) {
    return ParsedOrderItem(
      itemName: json['item_name'] ?? '',
      quantity: json['quantity'] ?? 1,
      specialInstructions: json['special_instructions'],
    );
  }
}

class ParsedOrder {
  final String? restaurantName;
  final List<ParsedOrderItem> items;
  final String? specialInstructions;
  final String? allergies;
  final String? deliveryTime;
  final bool isScheduled;

  ParsedOrder({
    this.restaurantName,
    required this.items,
    this.specialInstructions,
    this.allergies,
    this.deliveryTime,
    this.isScheduled = false,
  });

  factory ParsedOrder.fromJson(Map<String, dynamic> json) {
    return ParsedOrder(
      restaurantName: json['restaurant_name'],
      items: (json['items'] as List? ?? [])
          .map((item) => ParsedOrderItem.fromJson(item))
          .toList(),
      specialInstructions: json['special_instructions'],
      allergies: json['allergies'],
      deliveryTime: json['delivery_time'],
      isScheduled: json['is_scheduled'] ?? false,
    );
  }
}

final aiServiceProvider = Provider<AIService>((ref) {
  return AIService();
});

class AIService {
  // Using Groq API for faster and more reliable parsing
  static const String _apiKey = 'YOUR_GROQ_API_KEY';
  static const String _baseUrl = 'https://api.groq.com/openai/v1/chat/completions';

  Future<ParsedOrder?> parseOrder(
    String transcript,
    List<String> availableRestaurants,
  ) async {
    final prompt =
        '''
You are a food ordering assistant for "Food Express". 
Your task is to parse a voice transcript into a structured JSON order.

Transcript: "$transcript"

Available Restaurants: ${availableRestaurants.join(', ')}

Current Time: ${DateTime.now().toString()}

Instructions:
1. Identify the restaurant from the "Available Restaurants" list. If not found, use the most likely name mentioned.
2. Extract all food items and their quantities. Default quantity is 1 if not specified.
3. Extract special instructions (e.g., "no onion", "extra spicy").
4. Extract allergy information (e.g., "allergic to peanuts").
5. Extract delivery time or if it's a scheduled order.
6. If the user mentions a specific time like "8 PM", set "is_scheduled" to true and "delivery_time" to that time.

Return ONLY a JSON object with this exact structure:
{
  "restaurant_name": "string or null",
  "items": [
    {
      "item_name": "string",
      "quantity": number,
      "special_instructions": "string or null"
    }
  ],
  "special_instructions": "string or null (general)",
  "allergies": "string or null",
  "delivery_time": "string or null",
  "is_scheduled": boolean
}

Do not include any markdown formatting or extra text, just the raw JSON.
''';

    try {
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'model': 'llama-3.3-70b-versatile',
          'messages': [
            {
              'role': 'system',
              'content':
                  'You are a helpful food ordering assistant that only outputs JSON.',
            },
            {'role': 'user', 'content': prompt},
          ],
          'temperature': 0.1,
          'response_format': {'type': 'json_object'},
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final text = data['choices'][0]['message']['content'];
        final jsonResult = jsonDecode(text);
        return ParsedOrder.fromJson(jsonResult);
      } else {
        print('Groq Service Error: ${response.body}');
        return null;
      }
    } catch (e) {
      print('Groq Service Exception: $e');
      return null;
    }
  }
}
