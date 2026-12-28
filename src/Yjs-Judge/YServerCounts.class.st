"
I tell what the image of a YServer holds, so that a program outside can see whether all of it goes away again. `judge/crowd.mjs` asks me before and after many clients have used the server.

I am the pages of a server, and answer `/counts` with an object of JSON:

```st
YServer new
	folder: 'documents' asFileReference;
	pages: YServerCounts new;
	start
```

```smalltalk
YServerCounts new counts at: 'sockets'
```

- `processes` and `sockets` are those of the whole image, with the ones that bring me the question.
- `memory` is what all objects need together, in bytes. It takes a moment to count, and everything else waits.
- `pid` is the number of the virtual machine in the system.
"
Class {
	#name : 'YServerCounts',
	#superclass : 'Object',
	#category : 'Yjs-Judge',
	#package : 'Yjs-Judge'
}

{ #category : 'accessing' }
YServerCounts >> counts [

	^ OrderedDictionary new
		  at: 'pid' put: self pid;
		  at: 'processes' put: (Process allInstances count: [ :each | each isTerminated not ]);
		  at: 'sockets' put: (Socket allSubInstances count: [ :each | each isValid ]);
		  at: 'memory' put: self memory;
		  yourself
]

{ #category : 'accessing' }
YServerCounts >> handleRequest: aRequest [

	aRequest uri firstPathSegment = 'counts' ifFalse: [ ^ ZnResponse notFound: aRequest uri ].
	^ ZnResponse ok: (ZnEntity json: (YJsonWriter stringFrom: self counts))
]

{ #category : 'accessing' }
YServerCounts >> memory [
	"Answer how many bytes all objects need together. The virtual machine only tells how full its space for old objects is, and new ones are missing there."

	3 timesRepeat: [ Smalltalk garbageCollect ].
	^ SystemNavigation default allObjects inject: 0 into: [ :sum :each | sum + each sizeInMemory ]
]

{ #category : 'accessing' }
YServerCounts >> pid [

	^ self ffiCall: #( int getpid #( void ) ) module: LibC
]
