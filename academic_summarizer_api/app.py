
from pathlib import Path

import torch
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from transformers import AutoTokenizer, AutoModelForSeq2SeqLM

# Model location
MODEL_PATH = Path(__file__).parent / "SkillPilot_Academic_Summarization_V2"

print("Loading Academic Summarization Model...")

tokenizer = AutoTokenizer.from_pretrained(
    str(MODEL_PATH),
    local_files_only=True
)

model = AutoModelForSeq2SeqLM.from_pretrained(
    str(MODEL_PATH),
    local_files_only=True
)

model.eval()

print("Academic Summarization Model Loaded!")

# FastAPI application
app = FastAPI(
    title="SkillPilot Academic Summarizer API",
    description="Academic text summarization using SkillPilot's trained FLAN-T5 model.",
    version="1.0.0"
)

# Development CORS settings
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)


class SummaryRequest(BaseModel):
    text: str = Field(min_length=20, max_length=20000)


@app.get("/")
def home():
    return {
        "success": True,
        "message": "SkillPilot Academic Summarizer API is running!"
    }


@app.post("/summarize")
def summarize(request: SummaryRequest):

    try:
        input_text = "summarize: " + request.text

        inputs = tokenizer(
            input_text,
            return_tensors="pt",
            max_length=512,
            truncation=True
        )

        with torch.inference_mode():
            outputs = model.generate(
                **inputs,
                max_new_tokens=128,
                num_beams=4,
                no_repeat_ngram_size=3,
                repetition_penalty=1.2
            )

        summary = tokenizer.decode(
            outputs[0],
            skip_special_tokens=True
        )

        return {
            "success": True,
            "summary": summary
        }

    except Exception as error:
        raise HTTPException(
            status_code=500,
            detail=str(error)
        )
