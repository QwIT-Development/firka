//! `ui` export: builds flat UI trees.

pub use crate::bindings::firka::plugin::ui_types::{
    Align, ButtonStyle, Edge, NodeId, NodeKind, TextStyle, UiTree,
};
use crate::bindings::firka::plugin::ui_types::{Button, Card, Flex, Node, Text, Toggle};

/// Pushes nodes; children are pushed before their parents.
#[derive(Clone, Debug, Default)]
pub struct TreeBuilder {
    nodes: Vec<Node>,
}

impl TreeBuilder {
    pub fn new() -> Self {
        Self::default()
    }

    /// Appends a node and returns its id.
    pub fn push(&mut self, kind: NodeKind) -> NodeId {
        self.nodes.push(Node { key: None, kind });
        u32::try_from(self.nodes.len() - 1).unwrap_or(u32::MAX)
    }

    /// Sets the key of the node built last, which keeps its widget state across renders.
    pub fn keyed(&mut self, key: &str) -> NodeId {
        if let Some(node) = self.nodes.last_mut() {
            node.key = Some(key.to_owned());
        }
        self.last()
    }

    /// The id of the node pushed last; 0 when empty.
    pub fn last(&self) -> NodeId {
        self.nodes.len().saturating_sub(1) as NodeId
    }

    fn flex(
        &mut self,
        children: impl IntoIterator<Item = NodeId>,
        main: Align,
        cross: Align,
        gap: f32,
    ) -> NodeId {
        self.push(NodeKind::Column(Flex {
            children: children.into_iter().collect(),
            main,
            cross,
            gap,
        }))
    }

    pub fn column(&mut self, children: impl IntoIterator<Item = NodeId>) -> NodeId {
        self.flex(children, Align::Start, Align::Start, 0.0)
    }

    pub fn row(&mut self, children: impl IntoIterator<Item = NodeId>) -> NodeId {
        self.flex(children, Align::Start, Align::Center, 0.0)
    }

    pub fn text(&mut self, value: impl Into<String>) -> NodeId {
        self.push(NodeKind::Text(Text {
            value: value.into(),
            style: TextStyle::P14,
            color: None,
            max_lines: None,
        }))
    }

    pub fn heading(&mut self, value: impl Into<String>) -> NodeId {
        self.push(NodeKind::Heading(value.into()))
    }

    pub fn padding(&mut self, insets: Edge, child: NodeId) -> NodeId {
        self.push(NodeKind::Padding(
            crate::bindings::firka::plugin::ui_types::Padding { insets, child },
        ))
    }

    pub fn all_padding(&mut self, inset: f32, child: NodeId) -> NodeId {
        self.padding(
            Edge {
                left: inset,
                top: inset,
                right: inset,
                bottom: inset,
            },
            child,
        )
    }

    pub fn card(&mut self, children: impl IntoIterator<Item = NodeId>) -> NodeId {
        self.push(NodeKind::Card(Card {
            left: Vec::new(),
            center: children.into_iter().collect(),
            right: Vec::new(),
            on_tap: None,
            color: None,
        }))
    }

    pub fn button(&mut self, label: impl Into<String>, on_tap: impl Into<String>) -> NodeId {
        self.push(NodeKind::Button(Button {
            label: label.into(),
            icon: None,
            on_tap: on_tap.into(),
            style: ButtonStyle::Primary,
        }))
    }

    pub fn toggle(&mut self, value: bool, on_change: impl Into<String>) -> NodeId {
        self.push(NodeKind::Toggle(Toggle {
            value,
            on_change: on_change.into(),
        }))
    }

    pub fn list_view(&mut self, children: impl IntoIterator<Item = NodeId>) -> NodeId {
        self.push(NodeKind::ListView(
            crate::bindings::firka::plugin::ui_types::ListView {
                children: children.into_iter().collect(),
                on_refresh: None,
            },
        ))
    }

    /// Finishes the tree with `root`, which must be an id this builder returned.
    pub fn build(self, root: NodeId) -> UiTree {
        UiTree {
            nodes: self.nodes,
            root,
        }
    }
}
