
from pathlib import Path

import torch
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from transformers import AutoTokenizer, AutoModelForSeq2SeqLM

# V5 model location
MODEL_PATH = Path(
    r"C:\Users\123\OneDrive\Desktop\SkillPilot_Study_Model\SkillPilot_Academic_Summarization_V5_Final"
)

print("Loading SkillPilot V5 Academic Summarization Model...")

tokenizer = AutoTokenizer.from_pretrained(
    str(MODEL_PATH),
    local_files_only=True
)

model = AutoModelForSeq2SeqLM.from_pretrained(
    str(MODEL_PATH),
    local_files_only=True
)

model.eval()

print("SkillPilot V5 Model Loaded Successfully!")

app = FastAPI(
    title="SkillPilot V5 Academic Summarizer API",
    description="Academic summarization using the trained V5 FLAN-T5 model.",
    version="5.0.0"
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)


class SummaryRequest(BaseModel):
    text: str = Field(min_length=20, max_length=30000)


@app.get("/")
def home():
    return {
        "success": True,
        "version": "V5",
        "message": "SkillPilot V5 Academic Summarizer API is running!"
    }


@app.post("/summarize")
def summarize(request: SummaryRequest):
    try:
        input_text = "summarize: " + request.text

        inputs = tokenizer(
            input_text,
            return_tensors="pt",
            max_length=1024,
            truncation=True
        )

        with torch.inference_mode():
            outputs = model.generate(
                **inputs,
                max_new_tokens=768,
                num_beams=2,
                no_repeat_ngram_size=3
            )

        summary = tokenizer.decode(
            outputs[0],
            skip_special_tokens=True
        )

        return {
            "success": True,
            "version": "V5",
            "summary": summary
        }

    except Exception as error:
        raise HTTPException(
            status_code=500,
            detail=str(error)
        )
