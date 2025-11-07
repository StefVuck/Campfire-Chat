class AuthService {
  constructor() {
    this.baseUrl = 'http://localhost:4000/api';
  }

  async login(email, password) {
    const response = await fetch(`${this.baseUrl}/auth/login`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ email, password })
    });

    if (!response.ok) {
      const error = await response.json();
      throw new Error(error.error || 'Login failed');
    }

    return response.json();
  }

  async register(username, email, password) {
    const response = await fetch(`${this.baseUrl}/auth/register`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ username, email, password })
    });

    if (!response.ok) {
      const error = await response.json();
      throw new Error(error.error || 'Registration failed');
    }

    return response.json();
  }

  async getMe() {
    const token = this.getToken();
    if (!token) {
      throw new Error('No authentication token');
    }

    const response = await fetch(`${this.baseUrl}/auth/me`, {
      method: 'GET',
      headers: {
        'Authorization': `Bearer ${token}`,
        'Content-Type': 'application/json',
      }
    });

    if (!response.ok) {
      if (response.status === 401) {
        this.logout();
        throw new Error('Authentication expired');
      }
      throw new Error('Failed to get user info');
    }

    return response.json();
  }

  async apiCall(endpoint, options = {}) {
    const token = this.getToken();
    
    const config = {
      ...options,
      headers: {
        'Content-Type': 'application/json',
        ...(token && { 'Authorization': `Bearer ${token}` }),
        ...options.headers
      }
    };

    const response = await fetch(`${this.baseUrl}${endpoint}`, config);

    if (!response.ok) {
      if (response.status === 401) {
        this.logout();
        window.location.href = '/login';
        throw new Error('Authentication required');
      }
      
      const error = await response.json();
      throw new Error(error.error || 'API call failed');
    }

    return response.json();
  }

  storeToken(token) {
    localStorage.setItem('campfire_token', token);
  }

  getToken() {
    return localStorage.getItem('campfire_token');
  }

  storeUser(user) {
    localStorage.setItem('campfire_user', JSON.stringify(user));
  }

  getUser() {
    const user = localStorage.getItem('campfire_user');
    return user ? JSON.parse(user) : null;
  }

  logout() {
    localStorage.removeItem('campfire_token');
    localStorage.removeItem('campfire_user');
  }

  isAuthenticated() {
    return !!(this.getToken() && this.getUser());
  }

  requireAuth() {
    if (!this.isAuthenticated()) {
      window.location.href = '/login';
      return false;
    }
    return true;
  }
}

// Export as global for use in other scripts
window.AuthService = AuthService;