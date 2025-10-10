# 🎓 Peer Grading DAO

A decentralized autonomous organization for fair and transparent peer grading of assignments using Stacks blockchain.

## ✨ Features

- 📝 **Assignment Submission**: Submit assignments with content hashes for immutable reference
- 👥 **Peer Grading System**: Decentralized grading by registered community members
- 🏆 **Reputation System**: Build reputation through consistent participation
- 💰 **Incentive Mechanism**: Earn STX rewards for completing grading assignments
- 🚫 **Anti-Gaming**: Prevents self-grading and duplicate submissions
- 📊 **Transparent Scoring**: Average scores calculated from multiple peer reviews

## 🚀 Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing

### Installation

```bash
git clone <repository-url>
cd Peer-Grading-DAO
clarinet check
```

## 📖 Usage

### Register as a Grader 👨‍🏫

```clarity
(contract-call? .Peer-Grading-DAO register-grader)
```

### Submit an Assignment 📚

```clarity
(contract-call? .Peer-Grading-DAO submit-assignment "My Assignment" "content-hash-here" u3)
```

Parameters:
- `title`: Assignment title (max 100 characters)
- `content-hash`: SHA-256 hash of assignment content
- `required-grades`: Number of peer reviews needed

### Grade an Assignment ✅

```clarity
(contract-call? .Peer-Grading-DAO grade-assignment u1 u85 "feedback-hash")
```

Parameters:
- `assignment-id`: ID of assignment to grade
- `score`: Grade from 0-100
- `feedback-hash`: Hash of feedback content

### Query Functions 🔍

#### Get Assignment Details
```clarity
(contract-call? .Peer-Grading-DAO get-assignment u1)
```

#### Get Average Grade
```clarity
(contract-call? .Peer-Grading-DAO get-assignment-grade u1)
```

#### Check Grader Status
```clarity
(contract-call? .Peer-Grading-DAO get-grader-info 'SP1234...)
```

#### View Pending Assignments
```clarity
(contract-call? .Peer-Grading-DAO get-pending-assignments)
```

## 🏗️ Contract Architecture

### Data Structures

- **Assignments**: Store submission metadata and grading progress
- **Grades**: Individual peer review records
- **Graders**: Reputation and activity tracking
- **Assignment-Graders**: Mapping to prevent duplicate grading

### Key Functions

1. **register-grader**: Join the grading community
2. **submit-assignment**: Post work for peer review
3. **grade-assignment**: Evaluate submitted work
4. **get-assignment-grade**: Calculate average scores

## 🔒 Security Features

- ✅ Prevents self-grading
- ✅ One grade per grader per assignment
- ✅ Grade validation (0-100 range)
- ✅ Owner-only administrative functions
- ✅ Immutable grade records

## 💡 Economic Model

- Graders earn **1 STX** for each completed grading cycle
- Reputation increases with participation
- Quality maintained through decentralized consensus

## 🧪 Testing

```bash
clarinet test
```

## 📄 License

MIT License - Build the future of education together!

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

---

*Made with ❤️ for decentralized education*
