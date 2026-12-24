"
I tell that something happened to a document. `transaction` is the YTransaction it happened in, or nil.

My subclasses tell what. Ask a document for them with when:do: or with one of its messages that begin with `when`:

```smalltalk
| document |
document := YDocument new.
document when: YTransactionEnded do: [ :event | event origin traceCr ]
```
"
Class {
	#name : 'YDocumentEvent',
	#superclass : 'Announcement',
	#instVars : [
		'document',
		'transaction'
	],
	#category : 'Yjs-Core-Events',
	#package : 'Yjs-Core',
	#tag : 'Events'
}

{ #category : 'instance creation' }
YDocumentEvent class >> document: aDocument transaction: aTransaction [

	^ self new setDocument: aDocument transaction: aTransaction
]

{ #category : 'accessing' }
YDocumentEvent >> document [

	^ document
]

{ #category : 'testing' }
YDocumentEvent >> isNewFor: anObject [
	"Answer whether anObject may not know all that happened, so that an update must go to it. The origin of a change knows it, unless something that had waited in the document came with it."

	^ self origin ~~ anObject or: [ transaction isWithWaiting ]
]

{ #category : 'accessing' }
YDocumentEvent >> origin [
	"Answer what the code that made the change told about where it comes from."

	^ transaction ifNotNil: [ transaction origin ]
]

{ #category : 'initialization' }
YDocumentEvent >> setDocument: aDocument transaction: aTransaction [

	document := aDocument.
	transaction := aTransaction
]

{ #category : 'accessing' }
YDocumentEvent >> transaction [

	^ transaction
]
