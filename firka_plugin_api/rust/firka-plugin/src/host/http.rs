//! `http` import; needs net.http.

pub use crate::bindings::firka::plugin::http::Response;
use crate::bindings::firka::plugin::types::HostError;

/// Builds a request.
#[derive(Clone, Debug)]
pub struct Request {
    inner: crate::bindings::firka::plugin::http::Request,
}

impl Request {
    pub fn new(method: &str, url: &str) -> Self {
        Self {
            inner: crate::bindings::firka::plugin::http::Request {
                method: method.to_owned(),
                url: url.to_owned(),
                headers: Vec::new(),
                body: None,
                timeout_ms: None,
            },
        }
    }

    pub fn get(url: &str) -> Self {
        Self::new("GET", url)
    }

    pub fn post(url: &str) -> Self {
        Self::new("POST", url)
    }

    pub fn header(mut self, name: &str, value: &str) -> Self {
        self.inner.headers.push((name.to_owned(), value.to_owned()));
        self
    }

    pub fn body(mut self, body: impl Into<Vec<u8>>) -> Self {
        self.inner.body = Some(body.into());
        self
    }

    pub fn timeout_ms(mut self, timeout_ms: u32) -> Self {
        self.inner.timeout_ms = Some(timeout_ms);
        self
    }

    pub fn send(self) -> Result<Response, HostError> {
        crate::bindings::firka::plugin::http::send(&self.inner)
    }
}

/// GETs `url`.
pub fn get(url: &str) -> Result<Response, HostError> {
    Request::get(url).send()
}

impl Response {
    /// The body as text, invalid UTF-8 replaced.
    pub fn text(&self) -> String {
        String::from_utf8_lossy(&self.body).into_owned()
    }

    /// The first header named `name`, ignoring case.
    pub fn header(&self, name: &str) -> Option<&str> {
        self.headers
            .iter()
            .find(|(k, _)| k.eq_ignore_ascii_case(name))
            .map(|(_, v)| v.as_str())
    }

    /// Parses the body as JSON.
    #[cfg(feature = "serde")]
    pub fn json<T: serde::de::DeserializeOwned>(&self) -> Result<T, serde_json::Error> {
        serde_json::from_slice(&self.body)
    }
}
