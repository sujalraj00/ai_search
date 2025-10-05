"""
Centralized error handling utilities for the AI Search server.
"""
import traceback
import logging
from typing import Dict, Any, Optional
from fastapi import HTTPException
from fastapi.responses import JSONResponse

logger = logging.getLogger(__name__)

class ErrorCode:
    """Standard error codes for the application."""
    
    # Client errors (4xx)
    INVALID_REQUEST = "INVALID_REQUEST"
    MISSING_API_KEY = "MISSING_API_KEY"
    RATE_LIMIT_EXCEEDED = "RATE_LIMIT_EXCEEDED"
    UNAUTHORIZED = "UNAUTHORIZED"
    
    # Server errors (5xx)
    INTERNAL_SERVER_ERROR = "INTERNAL_SERVER_ERROR"
    SERVICE_UNAVAILABLE = "SERVICE_UNAVAILABLE"
    AI_SERVICE_ERROR = "AI_SERVICE_ERROR"
    MCP_CONNECTION_ERROR = "MCP_CONNECTION_ERROR"
    SEARCH_SERVICE_ERROR = "SEARCH_SERVICE_ERROR"

class AppError(Exception):
    """Base application error class."""
    
    def __init__(
        self,
        message: str,
        error_code: str = ErrorCode.INTERNAL_SERVER_ERROR,
        status_code: int = 500,
        details: Optional[Dict[str, Any]] = None
    ):
        self.message = message
        self.error_code = error_code
        self.status_code = status_code
        self.details = details or {}
        super().__init__(message)

class ClientError(AppError):
    """Client error (4xx status codes)."""
    
    def __init__(
        self,
        message: str,
        error_code: str = ErrorCode.INVALID_REQUEST,
        status_code: int = 400,
        details: Optional[Dict[str, Any]] = None
    ):
        super().__init__(message, error_code, status_code, details)

class ServerError(AppError):
    """Server error (5xx status codes)."""
    
    def __init__(
        self,
        message: str,
        error_code: str = ErrorCode.INTERNAL_SERVER_ERROR,
        status_code: int = 500,
        details: Optional[Dict[str, Any]] = None
    ):
        super().__init__(message, error_code, status_code, details)

def handle_error(error: Exception) -> Dict[str, Any]:
    """
    Handle and format errors consistently.
    
    Args:
        error: The exception to handle
        
    Returns:
        Dictionary containing error details
    """
    if isinstance(error, AppError):
        logger.warning(
            f"Application error: {error.error_code} - {error.message}",
            extra={"error_code": error.error_code, "details": error.details}
        )
        return {
            "success": False,
            "error": {
                "code": error.error_code,
                "message": error.message,
                "details": error.details
            },
            "result": None
        }
    
    elif isinstance(error, HTTPException):
        logger.warning(f"HTTP error: {error.status_code} - {error.detail}")
        return {
            "success": False,
            "error": {
                "code": "HTTP_ERROR",
                "message": str(error.detail),
                "details": {"status_code": error.status_code}
            },
            "result": None
        }
    
    else:
        # Log the full traceback for unexpected errors
        logger.error(
            f"Unexpected error: {str(error)}",
            exc_info=True,
            extra={"error_type": type(error).__name__}
        )
        return {
            "success": False,
            "error": {
                "code": ErrorCode.INTERNAL_SERVER_ERROR,
                "message": "An unexpected error occurred",
                "details": {"error_type": type(error).__name__}
            },
            "result": None
        }

def create_error_response(error: Exception) -> JSONResponse:
    """
    Create a JSON error response.
    
    Args:
        error: The exception to handle
        
    Returns:
        JSONResponse with error details
    """
    error_data = handle_error(error)
    
    # Determine status code
    if isinstance(error, AppError):
        status_code = error.status_code
    elif isinstance(error, HTTPException):
        status_code = error.status_code
    else:
        status_code = 500
    
    return JSONResponse(
        status_code=status_code,
        content=error_data
    )

def log_and_raise_error(
    message: str,
    error_code: str,
    status_code: int = 500,
    details: Optional[Dict[str, Any]] = None,
    original_error: Optional[Exception] = None
) -> None:
    """
    Log an error and raise an AppError.
    
    Args:
        message: Error message
        error_code: Error code
        status_code: HTTP status code
        details: Additional error details
        original_error: Original exception that caused this error
    """
    if original_error:
        logger.error(
            f"Error occurred: {message}",
            exc_info=original_error,
            extra={"error_code": error_code, "details": details}
        )
    else:
        logger.error(
            f"Error occurred: {message}",
            extra={"error_code": error_code, "details": details}
        )
    
    if status_code >= 500:
        raise ServerError(message, error_code, status_code, details)
    else:
        raise ClientError(message, error_code, status_code, details)

# Common error helpers
def missing_api_key_error(service_name: str) -> None:
    """Raise error for missing API key."""
    log_and_raise_error(
        f"{service_name} API key not configured",
        ErrorCode.MISSING_API_KEY,
        401,
        {"service": service_name}
    )

def service_unavailable_error(service_name: str, original_error: Exception) -> None:
    """Raise error for service unavailability."""
    log_and_raise_error(
        f"{service_name} service is currently unavailable",
        ErrorCode.SERVICE_UNAVAILABLE,
        503,
        {"service": service_name},
        original_error
    )

def ai_service_error(message: str, original_error: Exception) -> None:
    """Raise error for AI service issues."""
    log_and_raise_error(
        f"AI service error: {message}",
        ErrorCode.AI_SERVICE_ERROR,
        500,
        {"ai_service": "gemini"},
        original_error
    )

def search_service_error(message: str, original_error: Exception) -> None:
    """Raise error for search service issues."""
    log_and_raise_error(
        f"Search service error: {message}",
        ErrorCode.SEARCH_SERVICE_ERROR,
        500,
        {"search_service": "tavily"},
        original_error
    )

