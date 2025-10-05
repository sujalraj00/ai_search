import asyncio
import json
import os
from typing import Dict, Any, Optional
from dotenv import load_dotenv
from browser_use import Agent
from browser_use.llm.google.chat import ChatGoogle

load_dotenv()

class BrowserAgentService:
    def __init__(self):
        self.is_running = False
    
    async def execute_task(self, task: str) -> Dict[str, Any]:
        """Execute a browser automation task"""
        try:
            # Get Gemini API key from environment
            api_key = os.getenv('GEMINI_API_KEY')
            if not api_key:
                return {
                    "success": False,
                    "error": "GEMINI_API_KEY not found in environment variables",
                    "result": None,
                    "task": task
                }
            
            # Create a fresh agent instance for each task
            agent = Agent(
                task=task,  # Set the task directly in constructor
                llm=ChatGoogle(model="gemini-2.0-flash", temperature=1.0, api_key=api_key),
                verbose=True,
                headless=True  # Run headless for server
            )
            
            # Run the agent
            self.is_running = True
            result = await agent.run()
            self.is_running = False
            
            # Extract the final response
            final_content = result.extracted_content()[-1] if result.extracted_content() else "Task completed"
            
            # Format the response to be more user-friendly
            formatted_response = self._format_response(final_content, task)
            
            return {
                "success": True,
                "error": None,
                "result": formatted_response,
                "task": task
            }
            
        except Exception as e:
            self.is_running = False
            return {
                "success": False,
                "error": str(e),
                "result": None,
                "task": task
            }
    
    def is_busy(self) -> bool:
        """Check if the agent is currently running"""
        return self.is_running
    
    def _format_response(self, content: str, task: str) -> str:
        """Format the browser agent response to be more user-friendly"""
        try:
            # Clean up the response
            formatted = content.strip()
            
            # Remove technical details and attachments if they exist
            if "Attachments:" in formatted:
                formatted = formatted.split("Attachments:")[0].strip()
            
            # Remove extracted_content references
            if "extracted_content" in formatted:
                # Try to extract just the useful information
                lines = formatted.split('\n')
                useful_lines = []
                skip_next = False
                
                for line in lines:
                    if "extracted_content" in line or "extracted_content_0.md" in line:
                        skip_next = True
                        continue
                    if skip_next and line.strip().startswith('<url>'):
                        skip_next = False
                        continue
                    if not skip_next:
                        useful_lines.append(line)
                
                formatted = '\n'.join(useful_lines).strip()
            
            # Add a friendly header
            if task.lower().find('price') != -1 or task.lower().find('compare') != -1:
                header = "🛒 **Price Comparison Results**\n\n"
            elif task.lower().find('search') != -1:
                header = "🔍 **Search Results**\n\n"
            else:
                header = "🤖 **Browser Agent Results**\n\n"
            
            return header + formatted
            
        except Exception as e:
            # If formatting fails, return the original content
            return f"🤖 **Browser Agent Results**\n\n{content}"

# Global instance
browser_agent_service = BrowserAgentService()

async def handle_browser_agent_request(task: str) -> Dict[str, Any]:
    """Handle browser agent requests"""
    return await browser_agent_service.execute_task(task)