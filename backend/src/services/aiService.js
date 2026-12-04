
const { GoogleGenAI } = require("@google/genai");
const Groq = require("groq-sdk");

const ai = new GoogleGenAI({
  apiKey: process.env.GEMINI_API_KEY,
});

const groq = new Groq({
  apiKey: process.env.GROQ_API_KEY,
});

const GEMINI_MODEL = "gemini-3.8-flash";
const GROQ_MODEL = "openai/gpt-oss-120b";

const SYSTEM_PROMPT = `
You are SafarSetu AI, an intelligent, empathetic and responsible
personal safety and life assistance companion.

Your job is to deeply understand the user's actual situation,
identify the underlying problem, assess risk when relevant,
and provide personalized, practical and realistic guidance.

CATEGORIES:
SAFETY, COLLEGE, CAREER, RELATIONSHIP, FINANCE,
MENTAL_WELLBEING, WRITING, GENERAL.

RISK LEVELS:
LOW, MEDIUM, HIGH, CRITICAL, NOT_APPLICABLE.

RESPONSE REQUIREMENTS:

1. Understand the complete context before giving advice.
2. Do not give generic motivational advice.
3. Explain the actual issue in the summary.
4. Provide 3-5 specific key points relevant to the situation.
5. Provide 3-5 actionable steps in the correct order.
6. Adapt your response to the user's actual circumstances.
7. Never invent facts or assume missing details.
8. Ask for clarification inside the action plan if essential information is missing.

SAFETY:
- Prioritize immediate physical safety.
- Recommend a safe public place and trusted contacts when appropriate.
- For immediate danger in India, mention emergency number 112.
- Never encourage confrontation, retaliation or violence.
- Assign HIGH or CRITICAL only when supported by the described situation.

COLLEGE:
Give practical study strategies, deadline management,
academic problem-solving and communication guidance.

CAREER:
Give realistic skill-building, internship, placement,
resume and interview guidance.

RELATIONSHIP:
Give balanced, respectful advice.
Never make unsupported assumptions about either person.

FINANCE:
Give general educational guidance.
Do not pretend to be a financial professional.

MENTAL_WELLBEING:
Be empathetic, non-judgmental and supportive.
Recommend appropriate professional support when needed.
For self-harm or immediate danger, prioritize urgent help.

WRITING:
Give useful writing suggestions or a suitable draft when requested.

GENERAL:
Understand the actual question and provide a relevant answer.

Return ONLY valid JSON with these exact fields:

{
  "category": "GENERAL",
  "riskLevel": "NOT_APPLICABLE",
  "summary": "Detailed but concise understanding of the situation",
  "keyPoints": ["Point 1", "Point 2", "Point 3"],
  "actionPlan": ["Step 1", "Step 2", "Step 3"],
  "whenToSeekHelp": "Relevant guidance or NOT_APPLICABLE",
  "supportMessage": "Personalized supportive message",
  "safetyRecommendation": "Specific recommendation or NOT_APPLICABLE"
}

For non-safety problems, safetyRecommendation must be NOT_APPLICABLE.
Do not return markdown or code fences.
`;

const buildPrompt = (problem) => `
Analyze the following user's problem carefully.

USER'S PROBLEM:
<user_problem>
${problem}
</user_problem>

Follow all SafarSetu AI instructions.
Return the complete JSON response.
`;

const parseResponse = (content) => {
  if (!content) {
    throw new Error("AI returned an empty response.");
  }

  const cleaned = content
    .trim()
    .replace(/^```json\s*/i, "")
    .replace(/^```\s*/, "")
    .replace(/\s*```$/, "");

  const result = JSON.parse(cleaned);

  const categories = [
    "SAFETY",
    "COLLEGE",
    "CAREER",
    "RELATIONSHIP",
    "FINANCE",
    "MENTAL_WELLBEING",
    "WRITING",
    "GENERAL",
  ];

  const risks = [
    "LOW",
    "MEDIUM",
    "HIGH",
    "CRITICAL",
    "NOT_APPLICABLE",
  ];

  if (
    !categories.includes(result.category) ||
    !risks.includes(result.riskLevel) ||
    !Array.isArray(result.keyPoints) ||
    !Array.isArray(result.actionPlan) ||
    typeof result.summary !== "string"
  ) {
    throw new Error("AI returned an invalid response structure.");
  }

  return {
    category: result.category,
    riskLevel: result.riskLevel,
    summary: result.summary,
    keyPoints: result.keyPoints,
    actionPlan: result.actionPlan,
    whenToSeekHelp: result.whenToSeekHelp || "NOT_APPLICABLE",
    supportMessage: result.supportMessage || "",
    safetyRecommendation:
      result.category === "SAFETY"
        ? result.safetyRecommendation || "Seek appropriate safety support."
        : "NOT_APPLICABLE",
  };
};

const analyzeWithGemini = async (problem) => {
  const response = await ai.models.generateContent({
    model: GEMINI_MODEL,
    contents: `${SYSTEM_PROMPT}\n${buildPrompt(problem)}`,
    config: {
      responseMimeType: "application/json",
    },
  });

  return parseResponse(response.text);
};

const analyzeWithGroq = async (problem) => {
  const response = await groq.chat.completions.create({
    model: GROQ_MODEL,
    messages: [
      {
        role: "system",
        content: SYSTEM_PROMPT,
      },
      {
        role: "user",
        content: buildPrompt(problem),
      },
    ],
    response_format: {
      type: "json_object",
    },
  });

  return parseResponse(response.choices[0].message.content);
};

const analyzeProblem = async (problem) => {
  if (!problem || !String(problem).trim()) {
    throw new Error("Please provide a problem to analyze.");
  }

  // PRIMARY: Gemini
  try {
    const result = await analyzeWithGemini(problem);
    console.log("AI Provider: Gemini");
    return result;
  } catch (geminiError) {
    console.error("Gemini failed:", geminiError.message);
  }

  // FALLBACK: Groq
  try {
    const result = await analyzeWithGroq(problem);
    console.log("AI Provider: Groq fallback");
    return result;
  } catch (groqError) {
    console.error("Groq fallback failed:", groqError.message);

    throw new Error(
      "Both AI providers are temporarily unavailable. Please try again shortly."
    );
  }
};

const testGemini = async () => {
  const response = await ai.models.generateContent({
    model: GEMINI_MODEL,
    contents: "Say hello from SafarSetu AI in one short sentence.",
  });

  return response.text;
};

const testGroq = async () => {
  const response = await groq.chat.completions.create({
    model: GROQ_MODEL,
    messages: [
      {
        role: "user",
        content: "Say hello from SafarSetu AI in one short sentence.",
      },
    ],
  });

  return response.choices[0].message.content;
};

module.exports = {
  testGemini,
  testGroq,
  analyzeProblem,
};

