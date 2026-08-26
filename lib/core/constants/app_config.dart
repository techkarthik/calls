class AppConfig {
  static const String appName = 'CallMessenger';
  static const String appTitle = 'Client Calls';

  // Turso Database Credentials
  static const String tursoUrl = 'https://calls-techkarthik.aws-ap-south-1.turso.io';
  static const String tursoToken =
      'eyJhbGciOiJFZERTQSIsInR5cCI6IkpXVCJ9.eyJhIjoicnciLCJpYXQiOjE3ODc3MjUyODIsImlkIjoiMDFhMDNjYmEtNGEwMS03MDlhLWJkODUtY2FiY2NkMDZkYmQxIiwia2lkIjoibW9sNS1XSE1tQzE3X1BZazJza1M4cXdWOGJ1VnFmY3BQQ3BfMWphYS1nVSIsInJpZCI6ImQ3NDNjYmJjLWY4OWYtNGFmNy05YTM0LTg1YzE4NDVjYzlkOSJ9.MyRnbjDCbVspHAIOw9sG3nc04yHLXqftlD9oK4ZjmRnHl9XYGR2X3n-ikPCF584062Wp-dRTVx20G-nSuxtfDA';

  // Password hashing salt
  static const String salt = 'Calls_Turso_App_Secure_Salt_2026';
}
